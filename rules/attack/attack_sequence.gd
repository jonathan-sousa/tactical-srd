## Déroulé complet d'une attaque, partagé par l'action Attaque, l'attaque
## d'opportunité et les sorts à jet d'attaque (SpellDef.as_weapon) :
##
## 1. `begin` : munition dépensée, avantage ou désavantage, jet d'attaque.
##    Un attaquant caché est révélé par son jet. Le jet est un test d20
##    (D20Test) : Chance du Halfelin et Inspiration héroïque peuvent
##    suspendre l'attaque sur une décision.
## 2. `finish` : dégâts (Great Weapon Fighting, Savage Attacker, qui attend
##    le choix du jet gardé), maîtrises (Graze sur un échec, Sap et Slow sur
##    une touche), effet du sort (SpellAttacks.on_hit), chute de la cible.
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
	opportunity: bool = false,
	resume: ReactionWindow = null,
	off_hand: bool = false,
	readied: bool = false,
) -> Array[CombatEvent]:
	var kind := Targeting.attack_kind(attacker, target, weapon)

	var advantage := AdvantageResolver.for_attack(state, attacker, target, weapon)
	var prepared := AttackResolver.prepare_attack(
		attacker,
		target,
		weapon,
		ArmorClass.of(state, target),
		is_automatic_critical(attacker, target),
		Cover.cover_bonus(state, attacker, target)
	)
	prepared.advantage = advantage
	prepared.opportunity = opportunity
	prepared.ranged = kind == Targeting.AttackKind.RANGED
	prepared.off_hand = off_hand
	prepared.readied = readied

	# Un attaquant caché trahit sa position par son jet, qu'il touche ou
	# non (SRD « Unseen Attackers and Targets ») : on l'annonce d'abord.
	var events := Stealth.reveal(state, attacker, CombatantRevealedEvent.ATTACKED)

	# Sap : le désavantage ne vaut que pour une attaque. Vex : l'avantage non
	# plus, et seulement pour celui qui a touché.
	if Effects.remove_effect(state, attacker, Effect.SAPPED):
		events.append(EffectEndedEvent.new(attacker, Effect.SAPPED))
	if Effects.remove_effect_from(state, target, Effect.VEXED, attacker):
		events.append(EffectEndedEvent.new(target, Effect.VEXED))
	# Éclair traçant : l'avantage ne sert qu'à la prochaine attaque, de qui
	# que ce soit.
	if Effects.remove_effect(state, target, Effect.GUIDED):
		events.append(EffectEndedEvent.new(target, Effect.GUIDED))
	# Aider : la distraction ne sert qu'à une attaque.
	if (
		advantage.advantages.has(AdvantageResolver.TARGET_DISTRACTED)
		and Effects.remove_effect(state, target, Effect.HELPED)
	):
		events.append(EffectEndedEvent.new(target, Effect.HELPED))

	# Bénédiction : son d4 s'ajoute au jet, lancé avant le d20.
	prepared.blessing = BlessSpell.bonus(state, attacker, dice)
	prepared.bonus += prepared.blessing
	var test := D20Test.new(
		attacker, D20Test.Kind.ATTACK, D20Test.ATTACK, advantage.mode, prepared.bonus, prepared.target_armor_class
	)
	test.finish = func(rolled: D20Test, next_dice: Dice) -> Array[CombatEvent]:
		var result := AttackResolver.with_roll(prepared, rolled.roll)
		# Touchée, la cible peut lancer Bouclier par sa réaction : la suite
		# attend sa réponse, et le déplacement avec elle.
		if result.hit and ShieldSpell.is_offered(state, target):
			var rest_of_attack := func(final: AttackResult, after_dice: Dice) -> Array[CombatEvent]:
				return finish(state, final, after_dice)
			state.pending = ShieldWindow.new(result, rest_of_attack)
			if resume != null:
				state.suspended_moves.append(resume)
			var none: Array[CombatEvent] = []
			return none
		var rest := finish(state, result, next_dice)
		# Une question encore ouverte (jet gardé de Savage Attacker,
		# Inspiration sur les dégâts) : les dégâts attendent la réponse, et le
		# déplacement avec eux. Il est mis de côté ; CombatState.after_action
		# le reprend une fois la question répondue.
		if state.pending != null and resume != null:
			state.suspended_moves.append(resume)
		else:
			rest.append_array(Movement.resume_movement(state, resume))
		return rest
	events.append_array(D20Tests.roll(state, test, dice))
	return events


## Fin de l'attaque, une fois le jet d'attaque définitif. Émet le jet
## d'attaque (dégâts compris), puis les dégâts et leurs suites.
static func finish(state: CombatState, result: AttackResult, dice: Dice) -> Array[CombatEvent]:
	var attacker := result.attacker
	var target := result.target
	var weapon := result.weapon
	var mastery := weapon.mastery if attacker.definition.masters(weapon) else &""

	if not result.hit:
		var events: Array[CombatEvent] = [AttackRolledEvent.new(result)]
		# Graze : le modificateur de caractéristique, même en cas d'échec.
		var graze := attacker.damage_modifier(weapon)
		if mastery == WeaponDef.GRAZE and graze > 0:
			result.graze_damage = graze
			events.append_array(
				HitPoints.apply_damage(state, target, graze, result.damage_type, true, false, knocks_out(result))
			)
		return events

	var die_floor := Features.weapon_die_floor(attacker, weapon, result.ranged)
	var first := AttackResolver.roll_weapon_damage(result, dice, die_floor)
	var twice := Features.rolling_weapon_damage_twice(state, attacker, weapon)
	if twice != null:
		# Savage Attacker : deux jets, l'attaquant choisit celui qu'il garde.
		attacker.turn_uses[twice.id] = state.turn_count
		var second := AttackResolver.roll_weapon_damage(result, dice, die_floor)
		var resume := func(kept: DiceRoll, next_dice: Dice) -> Array[CombatEvent]:
			return _after_weapon_damage(state, result, kept, next_dice)
		state.pending = SavageAttackerWindow.new(result, first, second, resume, twice)
		return []
	return _after_weapon_damage(state, result, first, dice)


# Le jet des dés de l'arme est choisi : Inspiration héroïque possible sur un
# dé de dégâts (réglage « après chaque dé »), puis le reste de la touche.
static func _after_weapon_damage(
	state: CombatState, result: AttackResult, roll: DiceRoll, dice: Dice
) -> Array[CombatEvent]:
	AttackResolver.set_weapon_damage(result, roll)
	if not roll.rolls.is_empty() and D20Tests.offers_damage_inspiration(state, result.attacker):
		var resume := func(next_dice: Dice) -> Array[CombatEvent]: return _apply_hit(state, result, next_dice)
		state.pending = InspirationWindow.for_damage(result, resume)
		return []
	return _apply_hit(state, result, dice)


# Dés en plus (avantage, Attaque sournoise), puis les dégâts appliqués.
static func _apply_hit(state: CombatState, result: AttackResult, dice: Dice) -> Array[CombatEvent]:
	var attacker := result.attacker
	var target := result.target
	var weapon := result.weapon
	var extra_damage := Features.extra_damage_dice(state, attacker, target, weapon, result.roll.mode)
	for feature in extra_damage:
		if feature.once_per_turn:
			attacker.turn_uses[feature.id] = state.turn_count
		AttackResolver.roll_extra_damage(result, feature, extra_damage[feature], dice)
	var events: Array[CombatEvent] = [AttackRolledEvent.new(result)]
	# Les suites de la touche attendent la sauvegarde de Concentration de la
	# cible, qui peut suspendre le combat (Chance du Halfelin).
	var after := func(next_dice: Dice) -> Array[CombatEvent]: return _after_hit_damage(state, result, next_dice)
	events.append_array(
		HitPoints.apply_damage(
			state, target, result.damage, result.damage_type, false, result.critical, knocks_out(result), after
		)
	)
	return events


# Les dégâts de la touche subis : maîtrises, effet du sort, condition de
# l'arme.
static func _after_hit_damage(state: CombatState, result: AttackResult, dice: Dice) -> Array[CombatEvent]:
	var attacker := result.attacker
	var target := result.target
	var weapon := result.weapon
	var mastery := weapon.mastery if attacker.definition.masters(weapon) else &""
	var events: Array[CombatEvent] = []
	if target.is_down():
		return events

	match mastery:
		WeaponDef.SAP:
			events.append_array(
				Effects.apply_effect(
					state, Effect.new(Effect.SAPPED, target, attacker, Effect.Expiry.START_OF_SOURCE_TURN)
				)
			)
		WeaponDef.SLOW:
			if result.damage > 0:
				events.append_array(
					Effects.apply_effect(
						state, Effect.new(Effect.SLOWED, target, attacker, Effect.Expiry.START_OF_SOURCE_TURN)
					)
				)
		WeaponDef.VEX:
			if result.damage > 0:
				events.append_array(
					Effects.apply_effect(
						state, Effect.new(Effect.VEXED, target, attacker, Effect.Expiry.END_OF_SOURCE_NEXT_TURN)
					)
				)
	if weapon.spell != null:
		events.append_array(SpellAttacks.on_hit(state, attacker, target, weapon.spell))
	events.append_array(Conditions.on_hit(state, attacker, target, weapon, dice))
	return events


## L'attaque assomme-t-elle au lieu de tuer ? Attaquant non létal, et une
## attaque au corps à corps (SRD : « with a melee attack »).
static func knocks_out(result: AttackResult) -> bool:
	return not result.attacker.lethal and not result.ranged


## Conditions Unconscious et Paralyzed : toute touche à 5 ft ou moins est un
## critique.
static func is_automatic_critical(attacker: Combatant, target: Combatant) -> bool:
	return target.is_helpless() and Targeting.distance_feet(attacker, target) <= Movement.FEET_PER_SQUARE
