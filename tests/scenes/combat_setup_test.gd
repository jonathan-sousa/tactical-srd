## Le combat à jouer selon la façon de le lancer (CombatSetup), sans scène.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")

const DUO: Array[StringName] = [&"fighter_lvl1", &"rogue_lvl1"]
const FIGHTER: Array[StringName] = [&"fighter_lvl1"]
const NONE: Array[StringName] = []

var _registry: DataRegistry


func before() -> void:
	_registry = DataRegistry.default()


func _record() -> CombatRecord:
	var record := CombatRecord.new()
	record.seed_value = 42
	record.encounter_id = &"goblin_band"
	record.inspiration_offer = CombatState.InspirationOffer.NEVER
	for id in DUO:
		var member := PartyMember.fresh(_registry.character(id))
		member.hp = 5
		record.party.append(member)
	return record


func test_a_replay_plays_the_recorded_fight_again() -> void:
	var record := _record()
	var setup := CombatSetup.for_replay(_registry, record)
	setup.settle(false, false, 7, 3, CombatState.InspirationOffer.ON_EVERY_DIE)
	assert_bool(setup.is_valid()).is_true()
	assert_int(setup.mode).is_equal(CombatSetup.Mode.REPLAY)
	assert_str(setup.encounter.id).is_equal(&"goblin_band")
	assert_array(setup.party_ids).contains_exactly(DUO)
	assert_int(setup.members[0].hp).is_equal(5)
	assert_object(setup.replay).is_same(record)
	# La graine et le réglage du fichier ; un rejeu ne s'enregistre pas.
	assert_int(setup.seed_value).is_equal(42)
	assert_int(setup.inspiration_offer).is_equal(CombatState.InspirationOffer.NEVER)
	assert_bool(setup.recorded).is_false()


## Le groupe d'un rejeu passe par les mêmes bornes que celui d'une
## sauvegarde : pas plus de capacités que la fiche n'en donne.
func test_a_replayed_party_is_kept_within_its_sheets() -> void:
	var record := _record()
	record.party[0].resources[Feature.SECOND_WIND] = 50
	record.party[0].hp = 500
	var setup := CombatSetup.for_replay(_registry, record)
	assert_int(setup.members[0].uses_left(Feature.SECOND_WIND)).is_equal(
		_registry.character(&"fighter_lvl1").feature(Feature.SECOND_WIND).uses
	)
	assert_int(setup.members[0].hp).is_equal(_registry.character(&"fighter_lvl1").max_hp)


func test_a_skirmish_takes_the_default_party_unless_one_is_asked() -> void:
	var asked := CombatSetup.for_skirmish(_registry, &"goblin_band", DUO, FIGHTER)
	assert_array(asked.party_ids).contains_exactly(DUO)
	var by_default := CombatSetup.for_skirmish(_registry, &"goblin_band", NONE, FIGHTER)
	assert_array(by_default.party_ids).contains_exactly(FIGHTER)
	assert_bool(by_default.is_valid()).is_true()
	assert_array(by_default.members).is_empty()


func test_the_demo_uses_its_seed_and_the_default_inspiration_setting() -> void:
	var setup := CombatSetup.for_skirmish(_registry, &"goblin_band", DUO, FIGHTER)
	setup.settle(false, true, 7, 3, CombatState.InspirationOffer.NEVER)
	assert_int(setup.seed_value).is_equal(7)
	assert_int(setup.inspiration_offer).is_equal(CombatState.InspirationOffer.ON_FAILURE)
	assert_bool(setup.recorded).is_false()


func test_a_story_fight_keeps_what_the_party_carries_and_knows() -> void:
	var party: Array[PartyMember] = [PartyMember.fresh(_registry.character(&"fighter_lvl1"))]
	var known: Array[StringName] = [&"goblin_warrior"]
	var encounter := _registry.encounter(&"goblin_ambush")
	var setup := CombatSetup.for_story(_registry, encounter, FIGHTER, party, known)
	setup.settle(false, false, 7, 3, CombatState.InspirationOffer.NEVER)
	assert_bool(setup.is_valid()).is_true()
	assert_int(setup.mode).is_equal(CombatSetup.Mode.STORY)
	assert_object(setup.members[0]).is_same(party[0])
	assert_array(setup.known_monsters).contains_exactly(known)
	# Le joueur joue : son réglage, la graine imposée, et l'enregistrement.
	assert_int(setup.inspiration_offer).is_equal(CombatState.InspirationOffer.NEVER)
	assert_int(setup.seed_value).is_equal(3)
	assert_bool(setup.recorded).is_true()


func test_a_story_step_without_an_encounter_cannot_start() -> void:
	var setup := CombatSetup.for_story(_registry, null, FIGHTER, [], [])
	assert_bool(setup.is_valid()).is_false()


func test_the_scene_alone_takes_the_imposed_encounter_first() -> void:
	var imposed := Fixtures.encounter(Vector2i(12, 8), Vector2i(3, 3), [Vector2i(4, 3)])
	var setup := CombatSetup.standalone(_registry, &"goblin_ambush", imposed, FIGHTER)
	assert_object(setup.encounter).is_same(imposed)
	assert_str(setup.encounter_id).is_equal(&"test_encounter")
	var from_inspector := CombatSetup.standalone(_registry, &"goblin_ambush", null, FIGHTER)
	assert_str(from_inspector.encounter.id).is_equal(&"goblin_ambush")


func test_rigged_dice_keep_the_chosen_seed_and_record_nothing() -> void:
	var setup := CombatSetup.standalone(_registry, &"goblin_ambush", null, FIGHTER)
	setup.settle(true, false, 7, -1, CombatState.InspirationOffer.NEVER)
	assert_int(setup.seed_value).is_equal(-1)
	assert_bool(setup.recorded).is_false()


func test_without_a_chosen_seed_one_is_drawn() -> void:
	var setup := CombatSetup.standalone(_registry, &"goblin_ambush", null, FIGHTER)
	setup.settle(false, false, 7, -1, CombatState.InspirationOffer.ON_FAILURE)
	assert_int(setup.seed_value).is_greater_equal(0)
	assert_bool(setup.recorded).is_true()


func test_a_fight_cannot_start_without_everything_it_needs() -> void:
	var unknown_character: Array[StringName] = [&"fighter_lvl1", &"wizard_lvl1"]
	var three: Array[StringName] = [&"fighter_lvl1", &"rogue_lvl1", &"fighter_lvl1"]
	assert_bool(CombatSetup.standalone(_registry, &"nowhere", null, FIGHTER).is_valid()).is_false()
	assert_bool(CombatSetup.standalone(_registry, &"goblin_ambush", null, unknown_character).is_valid()).is_false()
	assert_bool(CombatSetup.standalone(_registry, &"goblin_ambush", null, NONE).is_valid()).is_false()
	# Deux cases de départ seulement.
	assert_bool(CombatSetup.standalone(_registry, &"goblin_ambush", null, three).is_valid()).is_false()
