## Traces de dés de combats joués par l'IA des deux côtés : chaque dé lancé,
## dans l'ordre, avec le tour où il l'a été, puis le résultat du combat.
##
## Les traces de référence (tests/fixtures/dice_traces/) ont été écrites par
## la 1.7.3. Le test tests/rules/dice_trace_test.gd vérifie que le jeu les
## reproduit à l'identique : un remaniement qui change un seul dé, ou l'ordre
## de deux dés, change les parties des joueurs et se voit ici. Seul un
## changement voulu des règles ou de l'IA les réécrit, avec
## scripts/write_dice_traces.gd.
##
## Les combats :
## - `goblin_ambush` : l'embuscade, avec le groupe frais ;
## - `goblin_band` : la bande, avec le groupe tel qu'il l'aborde dans
##   l'histoire (le Roublard porte la baguette, 7 charges, et a tiré une
##   flèche) ;
## - `goblin_band_wand` : la même, mais la baguette n'a plus que 2 charges et
##   le Roublard les dépense dès son premier tour (l'IA ne s'en sert jamais) :
##   dés des fléchettes et d20 de la dernière charge.
extends RefCounted

const TracingDice := preload("res://tests/helpers/tracing_dice.gd")

const FOLDER := "res://tests/fixtures/dice_traces"
const SEEDS: Array[int] = [42, 7, 1234]
const COMBATS: Array[StringName] = [&"goblin_ambush", &"goblin_band", &"goblin_band_wand"]
const WAND := &"wand_of_magic_missiles"
const WAND_CHARGES_SPENT := 2


## Chemin de la trace de référence d'un combat.
static func path_of(combat: StringName, seed_value: int) -> String:
	return FOLDER.path_join("%s-%d.txt" % [combat, seed_value])


## Joue le combat avec cette graine et rend sa trace, une ligne par entrée.
static func trace_of(combat: StringName, seed_value: int) -> PackedStringArray:
	var registry := DataRegistry.load_from()
	var definitions: Array[CharacterDef] = [registry.character(&"fighter_lvl1"), registry.character(&"rogue_lvl1")]
	var members: Array[PartyMember] = []
	if combat != &"goblin_ambush":
		members = [PartyMember.fresh(definitions[0]), PartyMember.fresh(definitions[1])]
		members[1].extra_items[WAND] = 1
		members[1].item_charges[WAND] = 7 if combat == &"goblin_band" else WAND_CHARGES_SPENT
		members[1].ammunition[&"shortbow"] = 19
	var encounter_id := &"goblin_ambush" if combat == &"goblin_ambush" else &"goblin_band"
	var state := CombatState.create_party(registry.encounter(encounter_id), definitions, members)
	var dice := TracingDice.new(seed_value)
	var sim := CombatSimulator.new(state, dice)
	var lines: PackedStringArray = ["début"]
	sim.start()
	_flush(dice, lines)
	var wand_used := combat != &"goblin_band_wand"
	while not sim.is_finished():
		var active := state.active()
		lines.append("round %d : %s %d" % [state.round, active.definition.id, active.number])
		if not wand_used and active.definition.id == &"rogue_lvl1" and _use_wand(state, active, dice):
			wand_used = true
			lines.append("baguette")
		else:
			sim.step()
		_flush(dice, lines)
	lines.append("fin : %s" % JSON.stringify(CombatRecord.outcome_of(state)))
	state.release()
	return lines


## Le Roublard dépense ses charges sur le premier ennemi qu'il peut viser,
## puis l'IA répond aux décisions ouvertes. Faux s'il ne peut pas encore
## (aucun ennemi en vue) : l'IA joue son tour.
static func _use_wand(state: CombatState, rogue: Combatant, dice: Dice) -> bool:
	var target: Combatant = null
	var wand := rogue.item_by_id(WAND) as MagicItemDef
	for enemy in state.living_enemies_of(rogue):
		if MagicAction.validate_target(state, rogue, wand, enemy).is_empty():
			target = enemy
			break
	if target == null:
		return false
	var targets: Array[Combatant] = []
	for i in MagicAction.darts_for(wand, WAND_CHARGES_SPENT):
		targets.append(target)
	var action := MagicAction.new(rogue, wand, WAND_CHARGES_SPENT, targets)
	if not action.validate(state).is_empty():
		return false
	action.execute(state, dice)
	while state.pending != null and not state.over:
		EnemyAI.decide(state).execute(state, dice)
	return true


static func _flush(dice: TracingDice, lines: PackedStringArray) -> void:
	lines.append_array(dice.trace)
	dice.trace.clear()
