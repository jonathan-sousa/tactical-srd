## Bouclier de la foi (SRD « Shield of Faith ») : « A shimmering field
## surrounds a creature of your choice within range, granting it a +2 bonus
## to Armor Class for the duration. » Action bonus, 60 ft, Concentration,
## 10 minutes. Le cinquième sort préparé de Thorgrim au niveau 2.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _thorgrim: Combatant
var _rollo: Combatant


func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(9, 2)])
	var party: Array[CharacterDef] = [LevelTwo.thorgrim_lvl2(), LevelTwo.rollo_lvl2()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 10, 1]))
	_thorgrim = _state.combatants[0]
	_rollo = _state.combatants[1]


func _shield_of_faith() -> SpellDef:
	for spell in _thorgrim.definition.spells:
		if spell.target_effect == Effect.SHIELD_OF_FAITH:
			return spell
	return null


func test_thorgrim_prepares_five_spells_at_level_two() -> void:
	var prepared := _thorgrim.definition.spells.filter(func(spell: SpellDef) -> bool: return not spell.is_cantrip())
	assert_int(prepared.size()).is_equal(5)
	assert_object(_shield_of_faith()).is_not_null()


func test_plus_two_armor_class_with_the_bonus_action() -> void:
	var before := ArmorClass.of(_state, _rollo)
	_run(CastSpellAction.new(_thorgrim, _shield_of_faith(), [_rollo] as Array[Combatant]))
	assert_int(ArmorClass.of(_state, _rollo)).is_equal(before + 2)
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()
	assert_int(_thorgrim.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_bool(Effects.has_effect(_state, _thorgrim, Effect.CONCENTRATING)).is_true()
	# Dix minutes : 100 rounds.
	assert_int(Effects.effect_on(_state, _rollo, Effect.SHIELD_OF_FAITH).value).is_equal(_state.round + 100)


func test_one_creature_within_60_feet() -> void:
	assert_int(CastSpellAction.targets_for(_shield_of_faith())).is_equal(1)
	_rollo.cell = Vector2i(2, 7)
	(
		assert_str(CastSpellAction.new(_thorgrim, _shield_of_faith(), [_rollo] as Array[Combatant]).validate(_state))
		. is_empty()
	)


func test_ends_with_the_concentration() -> void:
	var before := ArmorClass.of(_state, _rollo)
	_run(CastSpellAction.new(_thorgrim, _shield_of_faith(), [_rollo] as Array[Combatant]))
	Concentration.lose(_state, _thorgrim, ConcentrationLostEvent.DOWN)
	assert_int(ArmorClass.of(_state, _rollo)).is_equal(before)


## L'IA ne le lance pas : ses emplacements vont aux soins et à Bénédiction.
func test_the_ai_does_not_cast_it() -> void:
	var step := EnemyAI.next_action(_state, _thorgrim)
	var cast := step as CastSpellAction
	assert_bool(cast != null and cast.spell.target_effect == Effect.SHIELD_OF_FAITH).is_false()
