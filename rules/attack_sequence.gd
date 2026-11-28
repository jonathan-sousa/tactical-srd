## Déroulé complet d'une attaque, partagé par l'action Attaque et l'attaque
## d'opportunité :
##
## 1. `begin` : munition dépensée, avantage ou désavantage, jet d'attaque.
##    Un attaquant caché est révélé par son jet. Le jet est un test d20
##    (D20Test) : Chance du Halfelin et Inspiration héroïque peuvent
##    suspendre l'attaque sur une décision.
## 2. `finish` : dégâts (Great Weapon Fighting, Savage Attacker, qui attend
##    le choix du jet gardé), maîtrises (Graze sur un échec, Sap et Slow sur
##    une touche), chute de la cible.
##
## L'événement du jet d'attaque n'est émis qu'une fois les dégâts connus :
## le journal décrit l'attaque définitive.
class_name AttackSequence
extends RefCounted


## `resume` : déplacement à reprendre après une attaque d'opportunité.
static func begin(
	state: CombatState,
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	dice: Dice,
	is_opportunity: bool = false,
	resume: ReactionWindow = null,
	off_hand: bool = false,
) -> Array[CombatEvent]:
	var kind := state.attack_kind(attacker, target, weapon)
	_spend_thrown_weapon(attacker, weapon, kind)

	var advantage := AdvantageResolver.for_attack(state, attacker, target, weapon)
	var prepared := AttackResolver.prepare_attack(attacker, target, weapon, critical_on_hit(state, attacker, target), state.cover_bonus(attacker, target))
	prepared.advantage = advantage
	prepared.is_opportunity = is_opportunity
	prepared.is_ranged = kind == CombatState.AttackKind.RANGED
	prepared.off_hand = off_hand

	# Un attaquant caché trahit sa position par son jet, qu'il touche ou
	# non (SRD « Unseen Attackers and Targets ») : on l'annonce d'abord.
	var events := state.reveal(attacker, RevealedEvent.ATTACKED)

	# Sap : le désavantage ne vaut que pour une attaque. Vex : l'avantage non
	# plus, et seulement pour celui qui a touché.
	if state.remove_effect(attacker, Effect.SAPPED):
		events.append(EffectEndedEvent.new(attacker, Effect.SAPPED))
	if state.remove_effect_from(target, Effect.VEXED, attacker):
		events.append(EffectEndedEvent.new(target, Effect.VEXED))
	# Aider : la distraction ne sert qu'à une attaque.
	if advantage.advantages.has(AdvantageResolver.TARGET_DISTRACTED) and state.remove_effect(target, Effect.HELPED):
		events.append(EffectEndedEvent.new(target, Effect.HELPED))

	var test := D20Test.new(attacker, D20Test.Kind.ATTACK, D20Test.ATTACK, advantage.mode, prepared.attack_bonus, prepared.target_armor_class)
	test.finish = func(roll: D20Roll, next_dice: Dice) -> Array[CombatEvent]:
		var result := AttackResolver.with_d20(prepared, roll)
		var rest := finish(state, result, next_dice)
		rest.append_array(state.resume_movement(resume))
		return rest
	events.append_array(state.roll_test(test, dice))
	return events


## Attaque à l'aveugle sur une case vide : elle rate sans jet (« If the
## target isn't in the location you targeted, you miss »). Le javelot lancé
## est quand même perdu.
static func strike_empty_cell(state: CombatState, attacker: Combatant, cell: Vector2i, weapon: WeaponDef) -> Array[CombatEvent]:
	_spend_thrown_weapon(attacker, weapon, state.attack_kind_at(attacker, cell, weapon))
	return [AttackedEmptyCellEvent.new(attacker, cell, weapon)]


## Fin de l'attaque, une fois le jet d'attaque définitif. Émet le jet
## d'attaque (dégâts compris), puis les dégâts et leurs suites.
static func finish(state: CombatState, result: AttackResult, dice: Dice) -> Array[CombatEvent]:
	var attacker := result.attacker
	var target := result.target
	var weapon := result.weapon
	var mastery := weapon.mastery if attacker.definition.masters(weapon) else &""

	if not result.is_hit:
		var events: Array[CombatEvent] = [AttackRolledEvent.new(result)]
		# Graze : le modificateur de caractéristique, même en cas d'échec.
		var graze := attacker.damage_modifier(weapon)
		if mastery == WeaponDef.GRAZE and graze > 0:
			result.graze_damage = graze
			events.append_array(HitPoints.apply_damage(state, target, graze, result.damage_type, true, false, knocks_out(result)))
		return events

	var great_weapon_fighting := uses_great_weapon_fighting(attacker, weapon, result.is_ranged)
	var first := AttackResolver.roll_weapon_damage(result, dice, great_weapon_fighting)
	var savage_attacker := attacker.definition.has_feat(CharacterDef.SAVAGE_ATTACKER) \
		and attacker.savage_attacker_turn != state.turn_count
	if savage_attacker:
		# Savage Attacker : deux jets, l'attaquant choisit celui qu'il garde.
		attacker.savage_attacker_turn = state.turn_count
		var second := AttackResolver.roll_weapon_damage(result, dice, great_weapon_fighting)
		var resume := func(kept: DiceRoll, next_dice: Dice) -> Array[CombatEvent]: return _after_weapon_damage(state, result, kept, next_dice)
		state.pending = SavageAttackerWindow.new(result, first, second, resume)
		return []
	return _after_weapon_damage(state, result, first, dice)


# Le jet des dés de l'arme est choisi : Inspiration héroïque possible sur un
# dé de dégâts (réglage « après chaque dé »), puis le reste de la touche.
static func _after_weapon_damage(state: CombatState, result: AttackResult, roll: DiceRoll, dice: Dice) -> Array[CombatEvent]:
	AttackResolver.set_weapon_damage(result, roll)
	if state.offers_damage_inspiration(result.attacker):
		var resume := func(next_dice: Dice) -> Array[CombatEvent]: return _apply_hit(state, result, next_dice)
		state.pending = InspirationWindow.for_damage(result, resume)
		return []
	return _apply_hit(state, result, dice)


# Dés en plus (avantage, Attaque sournoise), dégâts appliqués, maîtrises.
static func _apply_hit(state: CombatState, result: AttackResult, dice: Dice) -> Array[CombatEvent]:
	var attacker := result.attacker
	var target := result.target
	var weapon := result.weapon
	var mastery := weapon.mastery if attacker.definition.masters(weapon) else &""
	AttackResolver.roll_advantage_damage(result, dice)
	if sneak_attack_applies(state, attacker, target, weapon, result.d20.mode):
		attacker.sneak_attack_turn = state.turn_count
		AttackResolver.roll_sneak_attack(result, dice)
	var events: Array[CombatEvent] = [AttackRolledEvent.new(result)]
	events.append_array(HitPoints.apply_damage(state, target, result.damage, result.damage_type, false, result.is_critical, knocks_out(result)))
	if target.is_down():
		return events

	match mastery:
		WeaponDef.SAP:
			events.append_array(state.apply_effect(Effect.new(Effect.SAPPED, target, attacker, Effect.Expiry.START_OF_SOURCE_TURN)))
		WeaponDef.SLOW:
			if result.damage > 0:
				events.append_array(state.apply_effect(Effect.new(Effect.SLOWED, target, attacker, Effect.Expiry.START_OF_SOURCE_TURN)))
		WeaponDef.VEX:
			if result.damage > 0:
				events.append_array(state.apply_effect(Effect.new(Effect.VEXED, target, attacker, Effect.Expiry.END_OF_SOURCE_NEXT_TURN)))
	return events


## L'attaque assomme-t-elle au lieu de tuer ? Attaquant non létal, et une
## attaque au corps à corps (SRD : « with a melee attack »).
static func knocks_out(result: AttackResult) -> bool:
	return not result.attacker.lethal and not result.is_ranged


## Attaque sournoise (Roublard), une fois par tour : arme Finesse ou à
## distance, et l'avantage, ou bien un allié non neutralisé à 5 ft de la
## cible sans désavantage. `mode` : avantage ou désavantage du jet.
static func sneak_attack_applies(state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef, mode: Dice.RollMode) -> bool:
	if attacker.definition.sneak_attack_dice.is_empty() or attacker.sneak_attack_turn == state.turn_count:
		return false
	if not weapon.has_property(WeaponDef.FINESSE) and weapon.kind != WeaponDef.Kind.RANGED:
		return false
	if mode == Dice.RollMode.ADVANTAGE:
		return true
	if mode == Dice.RollMode.DISADVANTAGE:
		return false
	for ally in state.combatants:
		if ally != attacker and ally.side == attacker.side and not ally.is_down() \
				and GridPathfinder.chebyshev(ally.position, target.position) <= 1:
			return true
	return false


## Condition Unconscious : toute touche à 5 ft ou moins est un critique.
static func critical_on_hit(state: CombatState, attacker: Combatant, target: Combatant) -> bool:
	return target.is_down() and state.distance_feet(attacker, target) <= CombatState.FEET_PER_SQUARE


## Great Weapon Fighting : arme de corps à corps à deux mains (ou
## polyvalente), maniée au corps à corps.
static func uses_great_weapon_fighting(attacker: Combatant, weapon: WeaponDef, is_ranged: bool) -> bool:
	return attacker.definition.fighting_style == CharacterDef.GREAT_WEAPON_FIGHTING \
		and not is_ranged \
		and (weapon.has_property(WeaponDef.TWO_HANDED) or weapon.has_property(WeaponDef.VERSATILE))


# Un javelot lancé quitte la main : un exemplaire de moins.
static func _spend_thrown_weapon(attacker: Combatant, weapon: WeaponDef, kind: CombatState.AttackKind) -> void:
	if kind == CombatState.AttackKind.RANGED and attacker.quantities.has(weapon.id):
		attacker.quantities[weapon.id] -= 1
