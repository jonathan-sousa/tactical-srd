## Enregistrement et rejeu d'un combat : chaque choix du joueur s'encode et
## se relit, le fichier est validé, et rejouer les choix avec la même graine
## redonne exactement le même combat.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")
const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const RecordedGames := preload("res://tests/helpers/recorded_games.gd")

var _state: CombatState
var _fighter: Combatant
var _goblin: Combatant


func before_test() -> void:
	var cells: Array[Vector2i] = [Vector2i(3, 1)]
	_state = Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(12, 3), Vector2i(0, 1), cells, [], Fixtures.goblin_warrior()),
		Fixtures.fighter_lvl1()
	)
	var dice: Array[int] = [10, 5]
	_state.start(FixedDice.new(dice))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]


## Encode puis relit, en passant par le texte JSON comme dans le fichier :
## même type d'action, même encodage.
func _round_trip(action: Action) -> Action:
	var entry := action.to_dict()
	assert_dict(entry).is_not_empty()
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(entry))
	var decoded := CombatRecord.action_from_dict(_state, _fighter, parsed)
	assert_object(decoded).is_not_null()
	assert_str((decoded.get_script() as Script).get_global_name()).is_equal(
		(action.get_script() as Script).get_global_name()
	)
	assert_dict(decoded.to_dict()).is_equal(entry)
	return decoded


func test_every_player_choice_round_trips() -> void:
	var javelin: WeaponDef = _fighter.definition.weapons[2]
	var move := _round_trip(MoveAction.new(_fighter, Vector2i(1, 0))) as MoveAction
	assert_that(move.destination).is_equal(Vector2i(1, 0))
	var attack := _round_trip(AttackAction.new(_fighter, _goblin, javelin)) as AttackAction
	assert_object(attack.target).is_same(_goblin)
	assert_object(attack.weapon).is_same(javelin)
	var blind := _round_trip(AttackAction.at_cell(_fighter, Vector2i(5, 2), javelin)) as AttackAction
	assert_bool(blind.is_blind()).is_true()
	var dodge := _round_trip(StandardAction.new(_fighter, StandardAction.DODGE)) as StandardAction
	assert_str(dodge.kind).is_equal(StandardAction.DODGE)
	var others: Array[Action] = [
		HideAction.new(_fighter),
		SecondWindAction.new(_fighter),
		SearchAction.new(_fighter),
		StandUpAction.new(_fighter),
		EndTurnAction.new(_fighter),
		OpportunityAttackAction.new(_fighter),
		DeclineReactionAction.new(_fighter),
		UseInspirationAction.new(_fighter),
		DeclineInspirationAction.new(_fighter),
	]
	for action in others:
		_round_trip(action)


func test_bad_entries_decode_to_null() -> void:
	var entries: Array[Dictionary] = [
		{},
		{"type": "fly"},
		{"type": 3},
		{"type": ["move"]},
		{"type": "move", "cell": [1]},
		{"type": "move", "cell": ["a", 2]},
		{"type": "attack", "cell": [3, 1], "weapon": "bazooka", "blind": false},
		{"type": "attack", "cell": [9, 0], "weapon": "greatsword", "blind": false},
		{"type": "attack", "cell": [3, 1], "weapon": 3, "blind": false},
		{"type": "interact", "kind": "juggle", "weapon": "greatsword", "cell": [0, 1]},
		{"type": "interact", "kind": "draw", "weapon": "bazooka", "cell": [0, 1]},
		{"type": "interact", "kind": "stow", "weapon": "greatsword", "cell": "ici"},
		{"type": "interact", "kind": 5, "weapon": "greatsword", "cell": [0, 1]},
		{"type": "interact", "kind": ["pick_up"], "weapon": "greatsword", "cell": [0, 1]},
		{"type": "trigger_readied", "response": {"type": "trigger_readied", "response": {"type": "end_turn"}}},
		{"type": "trigger_readied", "response": {"type": "ready", "response": "dodge", "trigger": "adjacent"}},
		{"type": "magic", "item": "bazooka", "charges": 1, "targets": [[3, 1]]},
		{"type": "magic", "item": "wand_of_magic_missiles", "charges": 1.5, "targets": [[3, 1]]},
		{"type": "magic", "item": "wand_of_magic_missiles", "charges": 1, "targets": "gobelin"},
		{"type": "magic", "item": "wand_of_magic_missiles", "charges": 1, "targets": [[3, 1], [9, 0]]},
		{"type": "standard", "kind": "teleport", "bonus": false},
		{"type": "hide"},
	]
	for entry in entries:
		await assert_error(func() -> void: CombatRecord.action_from_dict(_state, _fighter, entry)).is_success()
		(
			assert_object(CombatRecord.action_from_dict(_state, _fighter, entry))
			. override_failure_message("Accepté : %s" % entry)
			. is_null()
		)


## JSON lit tous les nombres en flottants : un entier y est un flottant sans
## partie décimale, fini, et assez petit pour être exact (2^53 au plus).
func test_whole_numbers_read_from_json() -> void:
	for whole: Variant in [12, 12.0, -3.0, 0.0, 9007199254740992.0, -9007199254740992.0]:
		assert_bool(RecordFields.is_whole_number(whole)).override_failure_message(str(whole)).is_true()
	for other: Variant in [2.5, INF, -INF, NAN, "12", true, null, [1], 1e300, -1e300, 9007199254740994.0]:
		assert_bool(RecordFields.is_whole_number(other)).override_failure_message(str(other)).is_false()


func test_json_round_trip_keeps_everything() -> void:
	var recorded := RecordedGames.record(3)
	var loaded := CombatRecord.from_json(recorded.to_json())
	assert_object(loaded).is_not_null()
	assert_int(loaded.seed_value).is_equal(3)
	assert_str(loaded.encounter_id).is_equal(&"goblin_ambush")
	assert_int(loaded.party.size()).is_equal(1)
	assert_str(loaded.party[0].id).is_equal("fighter_lvl1")
	assert_int(loaded.party[0].hp).is_equal(recorded.party[0].hp)
	assert_int(loaded.party[0].uses_left(Feature.SECOND_WIND)).is_equal(
		recorded.party[0].uses_left(Feature.SECOND_WIND)
	)
	assert_int(loaded.entries.size()).is_equal(recorded.entries.size())
	assert_dict(loaded.outcome).is_equal(recorded.outcome)


func test_invalid_files_are_rejected() -> void:
	var good: Dictionary = JSON.parse_string(RecordedGames.record(3).to_json())
	for broken: String in ["pas du json", "[]", "{}"]:
		assert_object(CombatRecord.from_json(broken)).is_null()
	var changes: Array[Array] = [
		["version", 99],
		["version", 0],
		["version", 6.5],
		["version", "7"],
		["version", float(CombatRecord.VERSION + 1)],
		["seed", "abc"],
		["seed", 1.5],
		["encounter", 3],
		["entries", "x"],
		["entries", [{"type": "end_turn"}, 3]],
		["inspiration_offer", -1],
		["inspiration_offer", 1.5],
		["inspiration_offer", 9],
		["party", []],
		["party", [{"def_id": "fighter_lvl1", "hp_current": 0, "resources": {"second_wind": 2}}]],
		["party", [{"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}]],
	]
	for change in changes:
		var copy := good.duplicate(true)
		copy[change[0]] = change[1]
		(
			assert_object(CombatRecord.from_json(JSON.stringify(copy)))
			. override_failure_message("Accepté : %s" % [change])
			. is_null()
		)


func test_a_malformed_outcome_is_read_as_no_outcome() -> void:
	var good: Dictionary = JSON.parse_string(RecordedGames.record(3).to_json())
	for outcome: Dictionary in [{"winner": 1, "round": 2, "hp": [5, "x"]}, {"winner": 1, "round": 2}]:
		var copy := good.duplicate(true)
		copy["outcome"] = outcome
		var loaded := CombatRecord.from_json(JSON.stringify(copy))
		assert_object(loaded).is_not_null()
		assert_dict(loaded.outcome).is_empty()


func test_replaying_the_choices_gives_the_same_combat() -> void:
	for seed_value: int in [1, 2, 4, 42]:
		var recorded := RecordedGames.record(seed_value)
		assert_array(recorded.entries).is_not_empty()
		var replayed := RecordedGames.replay(recorded)
		assert_object(replayed).override_failure_message("Graine %d : le rejeu a divergé" % seed_value).is_not_null()
		assert_dict(CombatRecord.outcome_of(replayed)).is_equal(recorded.outcome)


func test_a_different_choice_changes_or_breaks_the_replay() -> void:
	var recorded := RecordedGames.record(42)
	# Le joueur passe d'abord son tour : la suite des choix ne colle plus.
	recorded.entries.push_front({"type": EndTurnAction.RECORD})
	var replayed := RecordedGames.replay(recorded)
	var same := replayed != null and CombatRecord.outcome_of(replayed) == recorded.outcome
	assert_bool(same).is_false()


## Avant la v7, chaque personnage écrivait ses capacités sous leurs
## anciennes clés : chaque version de 2 à 6 se lit par la chaîne de
## migrations.
func test_records_from_version_2_to_6_are_upgraded() -> void:
	var good: Dictionary = JSON.parse_string(RecordedGames.record(3).to_json())
	var legacy := good.duplicate(true)
	legacy["party"] = [
		{"def_id": "fighter_lvl1", "hp_current": 9, "second_wind_uses": 1, "heroic_inspiration": false},
	]
	for version in range(2, CombatRecord.VERSION):
		legacy["version"] = float(version)
		var loaded := CombatRecord.from_json(JSON.stringify(legacy))
		assert_object(loaded).override_failure_message("v%d refusé" % version).is_not_null()
		if loaded == null:
			continue
		assert_int(loaded.party[0].hp).is_equal(9)
		assert_int(loaded.party[0].uses_left(Feature.SECOND_WIND)).is_equal(1)
		assert_int(loaded.party[0].uses_left(Feature.HEROIC_INSPIRATION)).is_equal(0)
		assert_int(loaded.entries.size()).is_equal((good["entries"] as Array).size())
	assert_int(int(good["version"])).is_equal(CombatRecord.VERSION)
	assert_dict(good["party"][0]["resources"]).is_equal({"second_wind": 2.0, "heroic_inspiration": 1.0})


func test_version_1_record_is_read_as_a_party_of_one() -> void:
	var v1 := {
		"version": 1,
		"seed": 7,
		"encounter": "goblin_ambush",
		"player": "fighter_lvl1",
		"player_hp": 9,
		"second_wind_uses": 1,
		"heroic_inspiration": false,
		"entries": [{"type": EndTurnAction.RECORD}],
		"outcome": {},
	}
	var loaded := CombatRecord.from_json(JSON.stringify(v1))
	assert_object(loaded).is_not_null()
	assert_int(loaded.party.size()).is_equal(1)
	assert_str(loaded.party[0].id).is_equal("fighter_lvl1")
	assert_int(loaded.party[0].hp).is_equal(9)
	assert_int(loaded.party[0].uses_left(Feature.SECOND_WIND)).is_equal(1)
	assert_bool(loaded.party[0].uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()
	assert_int(loaded.entries.size()).is_equal(1)
	v1.erase("player_hp")
	assert_object(CombatRecord.from_json(JSON.stringify(v1))).is_null()


func test_rogue_choices_round_trip() -> void:
	# Main libre et échange d'initiative (Alert) : l'allié est noté par sa case.
	var off_hand := AttackAction.new(_fighter, _goblin, _fighter.definition.weapons[0])
	off_hand.off_hand = true
	assert_bool((_round_trip(off_hand) as AttackAction).off_hand).is_true()
	var swap := _round_trip(SwapInitiativeAction.new(_fighter, _goblin)) as SwapInitiativeAction
	assert_object(swap.ally).is_same(_goblin)
	_round_trip(DeclineSwapAction.new(_fighter))


func test_attack_entries_without_off_hand_still_decode() -> void:
	var entry := {"type": AttackAction.RECORD, "cell": [3, 1], "weapon": "greatsword", "blind": false}
	var attack := CombatRecord.action_from_dict(_state, _fighter, entry) as AttackAction
	assert_object(attack).is_not_null()
	assert_bool(attack.off_hand).is_false()
