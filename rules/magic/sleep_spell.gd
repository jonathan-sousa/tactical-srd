## Sommeil (SRD « Sleep ») : « Each creature of your choice in a 5-foot-
## radius Sphere centered on a point within range must succeed on a Wisdom
## saving throw or have the Incapacitated condition until the end of its
## next turn, at which point it must repeat the save. If the target fails
## the second save, the target has the Unconscious condition for the
## duration. The spell ends on a target if it takes damage or someone
## within 5 feet of it takes an action to shake it out of the spell's
## effect. » Concentration, une minute.
##
## Choix du jeu (docs/rules-deviations.md) :
## - la sphère est centrée sur une intersection de la grille (Area) : le
##   point est à portée si l'une de ses cases l'est, et le lanceur doit en
##   voir une ;
## - les créatures choisies sont les ennemis du lanceur pris dans la zone,
##   jamais ses alliés ;
## - la première sauvegarde ratée pose Effect.DROWSY (Incapacitated : ni
##   action, ni action bonus, ni réaction ; il peut encore se déplacer), la
##   seconde Effect.ASLEEP (Unconscious : Combatant.asleep, à terre, ce
##   qu'il tient tombe). Les deux sont des effets de la Concentration du
##   lanceur : elle finit, ils finissent (Concentration.EFFECTS).
class_name SleepSpell
extends RefCounted

## Raison des sauvegardes (SavingThrowRolledEvent.reason).
const REASON := &"sleep"


## Cases de la sphère de `spell` centrée sur l'intersection `point` : dans
## le plateau et hors décor.
static func cells(state: CombatState, spell: SpellDef, point: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in Area.sphere_cells(spell.area_feet, point):
		if state.pathfinder.is_inside(cell) and not state.pathfinder.is_blocked(cell):
			found.append(cell)
	return found


## Refus de centrer la sphère sur `point`, ou vide : une case de la zone à
## portée, et une que le lanceur voit.
static func validate_point(state: CombatState, caster: Combatant, spell: SpellDef, point: Vector2i) -> StringName:
	var area := cells(state, spell, point)
	if area.is_empty():
		return Action.INVALID_CHOICE
	var in_range := false
	var seen := false
	for cell in area:
		if Targeting.cell_distance_feet(caster.cell, cell) <= spell.range_feet:
			in_range = true
		if Targeting.has_line_of_sight_to(state, caster, cell):
			seen = true
	if not in_range:
		return Action.TARGET_OUT_OF_RANGE
	if not seen:
		return Action.TARGET_NOT_VISIBLE
	return &""


## Ennemis du lanceur pris dans la sphère, dans l'ordre d'initiative :
## l'ordre de leurs sauvegardes.
static func targets(state: CombatState, caster: Combatant, spell: SpellDef, point: Vector2i) -> Array[Combatant]:
	var area := cells(state, spell, point)
	var found: Array[Combatant] = []
	for entry in state.initiative:
		var target := entry.combatant
		# Immunisé contre l'Épuisement (le squelette) : il réussit d'office.
		if target.dead or target.side == caster.side or Conditions.is_immune(target, Conditions.EXHAUSTION):
			continue
		if area.has(target.cell):
			found.append(target)
	return found


## Chance que `target` rate sa première sauvegarde, de 0.0 à 1.0.
static func fail_chance(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> float:
	return 1.0 - SavingThrows.success_chance(state, target, spell.save_ability, AreaSpells.save_dc(state, caster))


## Le sort part : la Concentration commence (une autre cesse), puis chaque
## ennemi de la zone fait sa sauvegarde, l'un après l'autre.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, point: Vector2i, free_cast: Feature, dice: Dice
) -> Array[CombatEvent]:
	var events := Concentration.begin(state, caster, spell, spell.concentration_rounds)
	var caught := targets(state, caster, spell, point)
	var cast_event := AreaSpellCastEvent.new(
		caster,
		spell,
		Vector2i.ZERO,
		cells(state, spell, point),
		caught,
		AreaSpells.save_dc(state, caster),
		caster.uses_left(Feature.SPELLCASTING)
	)
	cast_event.free_cast = free_cast
	events.append(cast_event)
	events.append_array(_save_from(state, caster, spell, caught, 0, dice))
	return events


## Sauvegarde de la créature `index`, puis la suite.
static func _save_from(
	state: CombatState, caster: Combatant, spell: SpellDef, caught: Array[Combatant], index: int, dice: Dice
) -> Array[CombatEvent]:
	if index == caught.size():
		return state.check_end()
	var target := caught[index]
	var then := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		if not success:
			events.append_array(_drowse(state, caster, spell, target))
		events.append_array(_save_from(state, caster, spell, caught, index + 1, next_dice))
		return events
	return SavingThrows.roll(
		state, target, spell.save_ability, AreaSpells.save_dc(state, caster), REASON, caster, then, dice
	)


## Première sauvegarde ratée : Incapacitated, jusqu'à la fin de son
## prochain tour. Il perd sa réaction (elle revient au début de son tour,
## où il ne peut de toute façon rien faire) et sa Concentration.
static func _drowse(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> Array[CombatEvent]:
	var end := Concentration.end_round(state, spell.concentration_rounds)
	var events := Effects.apply_effect(
		state, Effect.new(Effect.DROWSY, target, caster, Effect.Expiry.ROUND_REACHED, end)
	)
	target.reaction_available = false
	events.append_array(Concentration.lose(state, target, ConcentrationLostEvent.DOWN))
	# Un Clerc neutralisé : ceux qu'il a renvoyés ne le sont plus.
	events.append_array(TurnUndeadAction.end_from(state, target))
	return events


## Fin du tour de `combatant` : engourdi par Sommeil, il refait sa
## sauvegarde ; ratée, il s'endort. `then` est la suite du changement de
## tour : Callable(dice: Dice) -> Array[CombatEvent].
static func end_turn(state: CombatState, combatant: Combatant, then: Callable, dice: Dice) -> Array[CombatEvent]:
	var drowsy := Effects.effect_on(state, combatant, Effect.DROWSY)
	if drowsy == null:
		return then.call(dice)
	assert(dice != null, "Sommeil : il faut des dés pour changer de tour.")
	var caster := drowsy.source
	var after := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		Effects.remove(state, drowsy)
		if success:
			events.append(EffectEndedEvent.new(combatant, Effect.DROWSY))
		else:
			events.append_array(_fall_asleep(state, drowsy))
		events.append_array(then.call(next_dice))
		return events
	return SavingThrows.roll(
		state, combatant, Abilities.Ability.WISDOM, AreaSpells.save_dc(state, caster), REASON, caster, after, dice
	)


## Seconde sauvegarde ratée : endormi jusqu'à la fin du sort, à terre ; ce
## qu'il tient tombe, ses prises cessent. Tout un camp endormi ou hors de
## combat, le combat est fini (CombatState.check_end).
static func _fall_asleep(state: CombatState, drowsy: Effect) -> Array[CombatEvent]:
	var target := drowsy.target
	Effects.add_effect(state, Effect.new(Effect.ASLEEP, target, drowsy.source, drowsy.expiry, drowsy.value))
	Effects.add_effect(state, Effect.new(Effect.PRONE, target, target, Effect.Expiry.UNTIL_REMOVED))
	Effects.remove_effect(state, target, Effect.HIDDEN)
	var events: Array[CombatEvent] = [CombatantFellAsleepEvent.new(target)]
	events.append_array(GroundItems.drop_held(state, target))
	events.append_array(Grappling.release_grapples_of(state, target, GrappleEndedEvent.GRAPPLER_DOWN))
	events.append_array(state.check_end())
	return events


## Engourdi ou endormi par Sommeil ?
static func is_under(state: CombatState, target: Combatant) -> bool:
	return Effects.has_effect(state, target, Effect.DROWSY) or Effects.has_effect(state, target, Effect.ASLEEP)


## Des dégâts, ou une créature au contact qui le secoue (WakeAction),
## réveillent `target` : le sort cesse pour lui, engourdi ou endormi (il
## reste à terre).
static func wake(state: CombatState, target: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for id: StringName in [Effect.DROWSY, Effect.ASLEEP]:
		if Effects.remove_effect(state, target, id):
			events.append(EffectEndedEvent.new(target, id))
	return events
