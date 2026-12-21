## Conditions Empoisonné, Charmé et Effrayé (SRD 5.2.1, « Rules
## Glossary ») : ce qu'elles changent, et la touche qui les inflige.
##
## - Poisoned : « You have Disadvantage on attack rolls and ability
##   checks. »
## - Frightened : « You have Disadvantage on ability checks and attack
##   rolls while the source of fear is within line of sight. » et « You
##   can't willingly move closer to the source of fear. »
## - Charmed : « You can't attack the charmer or target the charmer with
##   damaging abilities or magical effects. » ; son charmeur a l'avantage
##   pour l'influencer (InfluenceAction).
##
## Chacune est un Effect : `source` est le charmeur ou la source de la peur,
## et c'est son tour qui fixe la fin de la condition. Une arme peut en
## infliger une sur une touche (WeaponDef.on_hit_condition), contre un jet
## de sauvegarde, jusqu'au début du prochain tour de l'attaquant (« until
## the start of the pirate's next turn »).
class_name Conditions
extends RefCounted

## Les conditions qu'une touche peut infliger. Chacune est aussi la raison
## de la sauvegarde qui l'évite (SavingThrowRolledEvent.reason) : la
## Résistance naine et Fey Ancestry y donnent l'avantage.
const ON_HIT: Array[StringName] = [Effect.POISONED, Effect.CHARMED, Effect.FRIGHTENED]
## Condition Épuisement (Exhaustion), que le jeu n'inflige pas : on peut
## seulement y être immunisé (CharacterDef.condition_immunities), ce qui
## protège du Sommeil (SleepSpell).
const EXHAUSTION := &"exhaustion"


## `combatant` est-il immunisé contre la condition `condition` (un id
## d'Effect, ou EXHAUSTION) ?
static func is_immune(combatant: Combatant, condition: StringName) -> bool:
	return combatant.definition.condition_immunities.has(condition)


## Condition Neutralisé (Incapacitated) : ni action, ni action bonus, ni
## réaction. Inconscient ou paralysé (`is_helpless`), engourdi par Sommeil,
## ou renvoyé par un Clerc ; engourdi ou renvoyé, il peut encore se
## déplacer.
static func is_incapacitated(state: CombatState, combatant: Combatant) -> bool:
	return (
		combatant.is_helpless()
		or Effects.has_effect(state, combatant, Effect.DROWSY)
		or Effects.has_effect(state, combatant, Effect.TURNED)
	)


## Les sources de la peur de `combatant` (condition Effrayé).
static func fear_sources(state: CombatState, combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for effect in state.effects:
		if effect.target == combatant and effect.id == Effect.FRIGHTENED:
			found.append(effect.source)
	return found


## Effrayé, et une source de sa peur en ligne de vue ?
static func sees_fear_source(state: CombatState, combatant: Combatant) -> bool:
	for source in fear_sources(state, combatant):
		if state.line_of_sight.is_clear(combatant.cell, source.cell):
			return true
	return false


## `combatant` est-il charmé par `charmer` ? Il ne peut alors ni l'attaquer,
## ni le viser d'un sort.
static func is_charmed_by(state: CombatState, combatant: Combatant, charmer: Combatant) -> bool:
	return Effects.has_effect_from(state, combatant, Effect.CHARMED, charmer)


## Désavantage à ses tests de caractéristique : empoisonné, ou effrayé avec
## la source de sa peur en vue.
static func has_check_disadvantage(state: CombatState, combatant: Combatant) -> bool:
	return Effects.has_effect(state, combatant, Effect.POISONED) or sees_fear_source(state, combatant)


## Cases où `mover`, effrayé, ne peut pas entrer : celles plus proches d'une
## source de sa peur que la case d'où il part (décision de MJ : il ne
## s'approche jamais, même par un détour).
static func feared_cells(state: CombatState, mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var sources := fear_sources(state, mover)
	if sources.is_empty():
		return cells
	var grid := state.encounter.grid_size
	for x in grid.x:
		for y in grid.y:
			var cell := Vector2i(x, y)
			for source in sources:
				if GridPathfinder.chebyshev(cell, source.cell) < GridPathfinder.chebyshev(mover.cell, source.cell):
					cells.append(cell)
					break
	return cells


## Après une touche de `weapon` : si l'arme inflige une condition, la cible
## fait son jet de sauvegarde, et la subit si elle le rate.
static func on_hit(
	state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef, dice: Dice
) -> Array[CombatEvent]:
	if weapon.on_hit_condition.is_empty() or target.is_down() or target.dead:
		return []
	# Immunisé (le squelette contre Empoisonné) : pas même de sauvegarde.
	if is_immune(target, weapon.on_hit_condition):
		return []
	var condition := weapon.on_hit_condition
	var then := func(success: bool, _next_dice: Dice) -> Array[CombatEvent]:
		if success:
			return []
		return Effects.apply_effect(state, Effect.new(condition, target, attacker, Effect.Expiry.START_OF_SOURCE_TURN))
	return SavingThrows.roll(
		state, target, weapon.on_hit_save_ability, weapon.on_hit_save_dc, condition, attacker, then, dice
	)
