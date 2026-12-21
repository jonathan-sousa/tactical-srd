## Source de magie (Ensorceleur niveau 2, SRD « Font of Magic ») : 2 points
## de sorcellerie, rendus par un repos long. « Converting Spell Slots to
## Sorcery Points. You can expend a spell slot to gain a number of Sorcery
## Points equal to the slot's level (no action required). » « Creating
## Spell Slots. As a Bonus Action, you can transform unexpended Sorcery
## Points into one spell slot » : 2 points pour un emplacement de niveau 1.
## Malevir au niveau 2 (trois emplacements), un gobelin au loin.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _malevir: Combatant


func before_test() -> void:
	_fight(LevelTwo.malevir_lvl2())


func _fight(definition: CharacterDef) -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(10, 6)])
	var party: Array[CharacterDef] = [definition]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 1]))
	_malevir = _state.combatants[0]


func test_two_sorcery_points_regained_by_a_long_rest() -> void:
	var feature := load("res://data/features/font_of_magic.tres") as Feature
	assert_int(feature.uses).is_equal(2)
	assert_int(feature.short_rest_regain).is_equal(0)
	assert_int(_malevir.uses_left(Feature.FONT_OF_MAGIC)).is_equal(2)
	assert_bool(Fixtures.malevir_lvl1().has_feature(Feature.FONT_OF_MAGIC)).is_false()


func test_a_slot_becomes_a_sorcery_point_without_an_action() -> void:
	_malevir.spend_use(Feature.FONT_OF_MAGIC)
	var events := _run(ConvertSpellSlotAction.new(_malevir))
	assert_int(_malevir.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_int(_malevir.uses_left(Feature.FONT_OF_MAGIC)).is_equal(2)
	assert_bool(_state.action_used or _state.bonus_action_used).is_false()
	var used := events[0] as FontOfMagicUsedEvent
	assert_bool(used.created).is_false()
	assert_int(used.points_left).is_equal(2)
	assert_int(used.slots_left).is_equal(2)


## « You can't have more Sorcery Points than the number shown in the
## table for your level. »
func test_no_more_points_than_the_table() -> void:
	assert_str(ConvertSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.SORCERY_POINTS_FULL)


func test_no_slot_to_convert() -> void:
	_malevir.spend_use(Feature.FONT_OF_MAGIC)
	while _malevir.uses_left(Feature.SPELLCASTING) > 0:
		_malevir.spend_use(Feature.SPELLCASTING)
	assert_str(ConvertSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_two_points_create_a_level_one_slot_with_the_bonus_action() -> void:
	_malevir.spend_use(Feature.SPELLCASTING)
	var events := _run(CreateSpellSlotAction.new(_malevir))
	assert_int(_malevir.uses_left(Feature.SPELLCASTING)).is_equal(3)
	assert_int(_malevir.uses_left(Feature.FONT_OF_MAGIC)).is_equal(0)
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()
	assert_bool((events[0] as FontOfMagicUsedEvent).created).is_true()


func test_creating_a_slot_needs_two_points_and_the_bonus_action() -> void:
	_malevir.spend_use(Feature.SPELLCASTING)
	_malevir.spend_use(Feature.FONT_OF_MAGIC)
	assert_str(CreateSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.NO_USES_LEFT)
	_malevir.resources[Feature.FONT_OF_MAGIC] = 2
	_state.bonus_action_used = true
	assert_str(CreateSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.BONUS_ACTION_ALREADY_USED)


## Décision de MJ : pas plus d'emplacements que la table n'en donne.
func test_no_more_slots_than_the_table() -> void:
	assert_str(CreateSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.SPELL_SLOTS_FULL)


func test_needs_font_of_magic() -> void:
	_fight(Fixtures.malevir_lvl1())
	assert_str(CreateSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.FEATURE_UNAVAILABLE)
	assert_str(ConvertSpellSlotAction.new(_malevir).validate(_state)).is_equal(Action.FEATURE_UNAVAILABLE)


## L'IA crée un emplacement quand elle n'en a plus.
func test_the_ai_creates_a_slot_when_none_is_left() -> void:
	while _malevir.uses_left(Feature.SPELLCASTING) > 0:
		_malevir.spend_use(Feature.SPELLCASTING)
	assert_object(EnemyAI.next_action(_state, _malevir)).is_instanceof(CreateSpellSlotAction)
