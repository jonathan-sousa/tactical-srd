## Les sorts dans l'IA de combat (EnemyAI) : quand un lanceur de sorts
## (Thorgrim, Malevir, joués par la démo et les simulations) lance un sort
## plutôt que de frapper. Des règles simples, dans l'ordre :
##
## 1. Soigner : un allié mourant à portée reçoit Mot de guérison (action
##    bonus), à défaut l'Étincelle divine (Conduit divin), Épargner les
##    mourants, Soins.
## 1 bis. Renvoi des morts-vivants (Conduit divin), dès que deux
##    morts-vivants ennemis au moins sont à portée.
## 2. Sans emplacement, en créer un par la Source de magie (action bonus) ;
##    sinon la Sorcellerie innée, par l'action bonus, dès qu'un ennemi est en
##    vue.
## 2 bis. Bénédiction, sans Concentration en cours, sur lui et les alliés
##    les plus proches (deux au moins), en gardant l'emplacement du soigneur.
## 2 ter. Un sort qui neutralise sur une sauvegarde ratée (Immobilisation de
##    personne de Milos), sans Concentration en cours, sur l'ennemi qui a le
##    plus de chances de rater ; à égalité, sa cible.
## 3. Un sort de zone qui prend au moins deux ennemis debout et aucun allié.
## 4. Un sort d'emplacement sur la cible : Éclair traçant, ou Projectile
##    magique s'il l'achève à coup sûr en moyenne. Un soigneur garde un
##    emplacement pour Mot de guérison.
## 5. Un sort mineur offensif, si ses dégâts moyens valent au moins ceux de
##    son arme : Poigne électrique au contact, sinon un sort à distance
##    (pas de désavantage avec un ennemi au contact). Sinon, s'il ne peut
##    pas frapper au contact ce tour-ci, un sort mineur à distance.
##
## Chaque règle rend une action valide, ou `null` : l'IA passe alors à la
## suivante, puis aux armes.
class_name SpellTactics
extends RefCounted


## Soins d'un allié mourant (règle 1), ou `null`.
static func healing_step(state: CombatState, actor: Combatant) -> Action:
	var spells := _healing_spells(actor)
	for ally in state.combatants:
		if ally.side != actor.side or not ally.is_dying():
			continue
		# Mot de guérison (action bonus), puis l'Étincelle divine, qui rend plus
		# de PV que les autres sorts sans emplacement, puis les autres sorts.
		var options: Array[Action] = []
		for spell in spells:
			if spell.casting_time == SpellDef.CastingTime.BONUS_ACTION:
				options.append(CastSpellAction.new(actor, spell, [ally] as Array[Combatant]))
		options.append(DivineSparkAction.new(actor, ally))
		for spell in spells:
			if spell.casting_time != SpellDef.CastingTime.BONUS_ACTION:
				options.append(CastSpellAction.new(actor, spell, [ally] as Array[Combatant]))
		for option in options:
			if option.validate(state).is_empty():
				return option
	return null


## Renvoi des morts-vivants (règle 1 bis), ou `null`.
static func turn_undead_step(state: CombatState, actor: Combatant) -> Action:
	if TurnUndeadAction.targets(state, actor).size() < 2:
		return null
	var turn := TurnUndeadAction.new(actor)
	return turn if turn.validate(state).is_empty() else null


## Source de magie, plus d'emplacement : en créer un (règle 2) ; sinon la
## Sorcellerie innée (règle 2), ou `null`.
static func buff_step(state: CombatState, actor: Combatant) -> Action:
	if actor.uses_left(Feature.SPELLCASTING) == 0:
		var create := CreateSpellSlotAction.new(actor)
		if create.validate(state).is_empty():
			return create
	if Effects.has_effect(state, actor, Effect.INNATE_SORCERY):
		return null
	var sorcery := InnateSorceryAction.new(actor)
	return sorcery if sorcery.validate(state).is_empty() else null


## Sort offensif contre `target` (règles 3 à 5), ou `null` : l'IA prend
## alors ses armes. `can_reach_melee` : il peut frapper `target` au
## contact ce tour-ci, d'ici ou après un déplacement.
static func attack_step(state: CombatState, actor: Combatant, target: Combatant, can_reach_melee: bool) -> Action:
	if state.action_used or target.is_down():
		return null
	var spells := CastSpellAction.spells_of(actor)
	if spells.is_empty():
		return null
	var bless := _bless_step(state, actor, spells)
	if bless != null:
		return bless
	var control := _control_step(state, actor, target, spells)
	if control != null:
		return control
	var area := _area_step(state, actor, spells)
	if area != null:
		return area
	var slot := _slot_step(state, actor, target, spells)
	if slot != null:
		return slot
	return _cantrip_step(state, actor, target, spells, can_reach_melee)


static func _healing_spells(actor: Combatant) -> Array[SpellDef]:
	var found: Array[SpellDef] = []
	for spell in CastSpellAction.spells_of(actor):
		if spell.is_healing() or spell.stabilizes:
			found.append(spell)
	# Mot de guérison d'abord (action bonus), puis le sort mineur, puis Soins.
	found.sort_custom(func(a: SpellDef, b: SpellDef) -> bool: return _healing_rank(a) < _healing_rank(b))
	return found


static func _healing_rank(spell: SpellDef) -> int:
	if spell.casting_time == SpellDef.CastingTime.BONUS_ACTION:
		return 0
	return 1 if spell.is_cantrip() else 2


## Règle 3 : la direction qui prend le plus d'ennemis debout (au moins
## deux), sans allié.
static func _area_step(state: CombatState, actor: Combatant, spells: Array[SpellDef]) -> Action:
	for spell in spells:
		# Sommeil (has_area_effect) : le mode démo ne le lance pas.
		if (
			not spell.has_area()
			or spell.has_area_effect()
			or not CastSpellAction.cast_reason(state, actor, spell).is_empty()
		):
			continue
		var best := Vector2i.ZERO
		var best_count := 1
		for direction in Area.DIRECTIONS:
			var enemies := 0
			var allies := 0
			for caught in AreaSpells.targets(state, actor, spell, direction):
				if caught.side == actor.side:
					allies += 1
				elif not caught.is_down():
					enemies += 1
			if allies == 0 and enemies > best_count:
				best = direction
				best_count = enemies
		if best != Vector2i.ZERO:
			var none: Array[Combatant] = []
			var action := CastSpellAction.new(actor, spell, none, best)
			if action.validate(state).is_empty():
				return action
	return null


## Règle 2 bis : Bénédiction, sur le lanceur et ses alliés les plus proches.
static func _bless_step(state: CombatState, actor: Combatant, spells: Array[SpellDef]) -> Action:
	if Effects.has_effect(state, actor, Effect.CONCENTRATING):
		return null
	for spell in spells:
		# Bouclier de la foi n'est pas lancé par l'IA : ses emplacements vont aux
		# soins et à Bénédiction.
		if spell.target_effect != Effect.BLESSED:
			continue
		var free := CastSpellAction.free_cast_of(actor, spell) != null
		if not free and actor.uses_left(Feature.SPELLCASTING) <= _slot_reserve(actor):
			continue
		var allies: Array[Combatant] = []
		for ally in state.combatants:
			if ally.side == actor.side and CastSpellAction.validate_target(state, actor, spell, ally).is_empty():
				allies.append(ally)
		allies.sort_custom(
			func(a: Combatant, b: Combatant) -> bool:
				return Targeting.distance_feet(actor, a) < Targeting.distance_feet(actor, b)
		)
		var targets := allies.slice(0, CastSpellAction.targets_for(spell))
		if targets.size() < 2:
			continue
		var action := CastSpellAction.new(actor, spell, targets)
		if action.validate(state).is_empty():
			return action
	return null


## Règle 2 ter : un sort qui neutralise (Immobilisation de personne, puis
## Injonction : l'ordre des sorts de la fiche), sur l'ennemi le plus
## susceptible de rater sa sauvegarde, qui ne l'est pas déjà et tient
## encore debout (ni inconscient, ni paralysé).
static func _control_step(state: CombatState, actor: Combatant, target: Combatant, spells: Array[SpellDef]) -> Action:
	for spell in spells:
		if spell.save_effect.is_empty():
			continue
		if spell.concentration_rounds > 0 and Effects.has_effect(state, actor, Effect.CONCENTRATING):
			continue
		var candidates: Array[Combatant] = [target]
		for combatant in state.combatants:
			if combatant.side != actor.side and combatant != target:
				candidates.append(combatant)
		var best: Combatant = null
		var best_chance := 0.0
		for candidate in candidates:
			if candidate.is_helpless() or Effects.has_effect(state, candidate, spell.save_effect):
				continue
			if not CastSpellAction.new(actor, spell, [candidate]).validate(state).is_empty():
				continue
			var chance := SaveSpells.fail_chance(state, actor, spell, candidate)
			if best == null or chance > best_chance:
				best = candidate
				best_chance = chance
		if best != null:
			return CastSpellAction.new(actor, spell, [best])
	return null


## Emplacements qu'un soigneur garde pour Mot de guérison : 1 s'il connaît un
## sort de soins de niveau 1, 0 sinon.
static func _slot_reserve(actor: Combatant) -> int:
	return 1 if _healing_spells(actor).any(func(s: SpellDef) -> bool: return not s.is_cantrip()) else 0


## Règle 4 : Éclair traçant, ou Projectile magique qui achève la cible.
static func _slot_step(state: CombatState, actor: Combatant, target: Combatant, spells: Array[SpellDef]) -> Action:
	var reserve := _slot_reserve(actor)
	for spell in spells:
		if spell.is_cantrip() or spell.is_healing() or spell.has_area() or spell.has_target_effect():
			continue
		if spell.casting_time == SpellDef.CastingTime.REACTION:
			continue
		var free := CastSpellAction.free_cast_of(actor, spell) != null
		if not free and actor.uses_left(Feature.SPELLCASTING) <= reserve:
			continue
		var targets: Array[Combatant] = []
		if spell.has_attack_roll() or spell.has_target_save():
			targets = [target]
		else:
			var darts := spell.darts_at(spell.level)
			if target.hp > floori(darts * DiceExpression.parse(spell.damage_dice).average()):
				continue
			for i in darts:
				targets.append(target)
		var action := CastSpellAction.new(actor, spell, targets)
		if action.validate(state).is_empty():
			return action
	return null


## Règle 5 : un sort mineur offensif.
static func _cantrip_step(
	state: CombatState, actor: Combatant, target: Combatant, spells: Array[SpellDef], can_reach_melee: bool
) -> Action:
	var adjacent := GridPathfinder.chebyshev(actor.cell, target.cell) <= 1
	var prefers_spells := _best_cantrip_damage(spells) >= _best_weapon_damage(actor)
	if not prefers_spells and can_reach_melee:
		return null
	var candidates: Array[SpellDef] = []
	for spell in spells:
		if not spell.is_cantrip() or not (spell.has_attack_roll() or spell.has_target_save()):
			continue
		var touch := spell.range_feet <= Movement.FEET_PER_SQUARE
		# Au contact : le sort de contact d'abord (pas de désavantage).
		if touch and adjacent:
			candidates.push_front(spell)
		elif not touch:
			candidates.append(spell)
	for spell in candidates:
		var action := CastSpellAction.new(actor, spell, [target] as Array[Combatant])
		if action.validate(state).is_empty():
			return action
	return null


static func _best_cantrip_damage(spells: Array[SpellDef]) -> float:
	var best := 0.0
	for spell in spells:
		if spell.is_cantrip() and (spell.has_attack_roll() or spell.has_target_save()):
			best = maxf(best, DiceExpression.parse(spell.damage_dice).average())
	return best


static func _best_weapon_damage(actor: Combatant) -> float:
	var best := 0.0
	for weapon in actor.weapons():
		var ranged := weapon.kind == WeaponDef.Kind.RANGED
		var average := WeaponDamage.dice(actor, weapon, ranged).average()
		best = maxf(best, average + WeaponDamage.modifier(actor, weapon, false))
	return best
