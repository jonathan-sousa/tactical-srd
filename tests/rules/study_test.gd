## Action Étudier (SRD « Study ») : un test d'Intelligence pour se rappeler
## ce que l'on sait d'une créature. La compétence vient de la table « Areas
## of Knowledge » (Arcanes pour les Fées, comme les gobelins). Décision de
## MJ : DD 10 ; la réussite fait connaître ce type de monstre (PV exacts,
## attaques, capacités) pour toute la partie.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant


## Roublard (joue en premier) et Guerrier contre des gobelins.
func _fight(goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = [], enemy: CharacterDef = null) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 2), Vector2i(0, 0)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked, enemy)
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls: Array = [2, 20]
	for cell in goblin_cells:
		rolls.append(2)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.active()).is_same(_rogue)


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[2 + index]


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(_state)).is_empty()
	return action.execute(_state, _dice(rolls))


func _studied(events: Array[CombatEvent]) -> StudyAttemptedEvent:
	for event in events:
		if event is StudyAttemptedEvent:
			return event
	return null


func test_goblins_are_fey_known_through_arcana() -> void:
	assert_str(Fixtures.bare_goblin().creature_type).is_equal(CharacterDef.FEY)
	assert_str(StudyAction.skill_for(Fixtures.bare_goblin())).is_equal(CharacterDef.ARCANA)
	assert_str(StudyAction.skill_for(Fixtures.goblin_minion())).is_equal(CharacterDef.ARCANA)


func test_a_successful_study_makes_the_monster_known() -> void:
	_fight([Vector2i(6, 2)])
	assert_bool(Knowledge.knows(_state, _goblin().definition)).is_false()
	# Roublard : Intelligence 12 (+1), sans maîtrise des Arcanes ; 9 + 1 = 10.
	var events := _run(StudyAction.new(_rogue, _goblin()), [9])
	assert_bool(_state.action_used).is_true()
	var studied := _studied(events)
	assert_object(studied).is_not_null()
	assert_str(studied.skill).is_equal(CharacterDef.ARCANA)
	assert_int(studied.bonus).is_equal(1)
	assert_int(studied.dc).is_equal(StudyAction.DC)
	assert_bool(studied.success).is_true()
	assert_bool(Knowledge.knows(_state, _goblin().definition)).is_true()
	assert_array(_state.known_monsters).contains_exactly([&"goblin_warrior"])


func test_a_failed_study_teaches_nothing() -> void:
	_fight([Vector2i(6, 2)])
	var studied := _studied(_run(StudyAction.new(_rogue, _goblin()), [8]))
	assert_bool(studied.success).is_false()
	assert_bool(Knowledge.knows(_state, _goblin().definition)).is_false()


func test_knowing_a_kind_covers_every_monster_of_that_kind() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_run(StudyAction.new(_rogue, _goblin(0)), [15])
	assert_bool(Knowledge.knows(_state, _goblin(1).definition)).is_true()
	_state.action_used = false
	assert_str(StudyAction.new(_rogue, _goblin(1)).validate(_state)).is_equal(Action.ALREADY_KNOWN)


func test_exact_hp_are_shown_for_the_party_and_studied_monsters() -> void:
	_fight([Vector2i(6, 2)])
	assert_bool(Knowledge.shows_exact_hp(_state, _fighter)).is_true()
	assert_bool(Knowledge.shows_exact_hp(_state, _goblin())).is_false()
	_run(StudyAction.new(_rogue, _goblin()), [15])
	assert_bool(Knowledge.shows_exact_hp(_state, _goblin())).is_true()


func test_characters_are_always_known() -> void:
	_fight([Vector2i(6, 2)])
	assert_bool(Knowledge.knows(_state, _fighter.definition)).is_true()
	assert_str(StudyAction.new(_rogue, _fighter).validate(_state)).is_equal(Action.TARGET_NOT_ENEMY)


func test_one_can_only_study_a_creature_one_sees() -> void:
	var wall: Array[Vector2i] = [
		Vector2i(3, 0),
		Vector2i(3, 1),
		Vector2i(3, 2),
		Vector2i(3, 3),
		Vector2i(3, 4),
		Vector2i(3, 5),
		Vector2i(3, 6),
		Vector2i(3, 7)
	]
	_fight([Vector2i(6, 2)], wall)
	assert_str(StudyAction.new(_rogue, _goblin()).validate(_state)).is_equal(Action.TARGET_NOT_VISIBLE)


func test_studying_takes_the_action() -> void:
	_fight([Vector2i(6, 2)])
	_state.action_used = true
	assert_str(StudyAction.new(_rogue, _goblin()).validate(_state)).is_equal(Action.ACTION_ALREADY_USED)


func test_known_monsters_carry_over_to_the_next_fight() -> void:
	var known: Array[StringName] = [&"goblin_warrior"]
	var starts: Array[Vector2i] = [Vector2i(0, 2)]
	var party: Array[CharacterDef] = [Fixtures.rogue_lvl1()]
	var enemies: Array[Vector2i] = [Vector2i(6, 2)]
	var state := CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, enemies), party, [], known)
	assert_bool(Knowledge.knows(state, state.combatants[1].definition)).is_true()


func test_studying_is_recorded_and_read_back() -> void:
	_fight([Vector2i(6, 2)])
	var entry := StudyAction.new(_rogue, _goblin()).to_dict()
	var decoded := CombatRecord.action_from_dict(_state, _rogue, entry) as StudyAction
	assert_object(decoded).is_not_null()
	assert_object(decoded.target).is_same(_goblin())
