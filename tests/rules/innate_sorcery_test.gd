## Sorcellerie innée de Malevir (SRD 5.2.1 « Innate Sorcery ») : action
## bonus, deux utilisations par repos long ; pendant une minute (10
## rounds), avantage aux attaques de sort et +1 au DD des sorts (12 → 13).
extends "res://tests/helpers/rules_suite.gd"

var _sorcerer: Combatant
var _goblin: Combatant


## Malevir en (0, 0), joue le premier ; un gobelin de base (40 PV) en
## `goblin_cell`.
func _fight(goblin_cell: Vector2i = Vector2i(4, 0)) -> void:
	var goblins: Array[Vector2i] = [goblin_cell]
	_state = Fixtures.solo_combat(Fixtures.encounter(Vector2i(12, 6), Vector2i(0, 0), goblins), Fixtures.malevir_lvl1())
	_state.start(_dice([20, 1]))
	_sorcerer = _state.combatants[0]
	_goblin = _state.combatants[1]
	_goblin.definition.max_hp = 40
	_goblin.hp = 40
	assert_object(_state.active()).is_same(_sorcerer)


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_sorcerer):
		if known.id == id:
			return known
	return null


func _is_active() -> bool:
	return Effects.has_effect(_state, _sorcerer, Effect.INNATE_SORCERY)


func test_innate_sorcery_takes_the_bonus_action_and_a_use() -> void:
	_fight()
	var action := InnateSorceryAction.new(_sorcerer)
	assert_int(action.cost(_state)).is_equal(Action.Cost.BONUS_ACTION)
	_run(action)
	assert_bool(_is_active()).is_true()
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()
	assert_int(_sorcerer.uses_left(Feature.INNATE_SORCERY)).is_equal(1)
	assert_str(InnateSorceryAction.new(_sorcerer).validate(_state)).is_equal(Action.BONUS_ACTION_ALREADY_USED)


func test_two_uses_only() -> void:
	_fight()
	_sorcerer.spend_use(Feature.INNATE_SORCERY)
	_sorcerer.spend_use(Feature.INNATE_SORCERY)
	assert_str(InnateSorceryAction.new(_sorcerer).validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_only_a_sorcerer_has_it() -> void:
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(12, 6), Vector2i(0, 0), [Vector2i(4, 0)] as Array[Vector2i]),
		Fixtures.thorgrim_lvl1()
	)
	state.start(_dice([20, 1]))
	assert_str(InnateSorceryAction.new(state.combatants[0]).validate(state)).is_equal(Action.FEATURE_UNAVAILABLE)


func test_spell_attacks_have_advantage_but_not_weapons() -> void:
	_fight()
	_run(InnateSorceryAction.new(_sorcerer))
	var fire_bolt := _spell(&"fire_bolt").as_weapon()
	assert_array(AdvantageResolver.for_attack(_state, _sorcerer, _goblin, fire_bolt).advantages).contains(
		[AdvantageResolver.INNATE_SORCERY]
	)
	var dagger := _sorcerer.definition.weapon_by_id(&"dagger")
	assert_array(AdvantageResolver.for_attack(_state, _sorcerer, _goblin, dagger).advantages).is_empty()


func test_the_spell_save_dc_rises_by_one() -> void:
	_fight()
	assert_int(AreaSpells.save_dc(_state, _sorcerer)).is_equal(12)
	_run(InnateSorceryAction.new(_sorcerer))
	assert_int(AreaSpells.save_dc(_state, _sorcerer)).is_equal(13)


func test_it_lasts_one_minute() -> void:
	_fight()
	_run(InnateSorceryAction.new(_sorcerer))
	assert_int(_state.round).is_equal(1)
	# Au début de son tour du round 10, il reste un round ; au round 11, la
	# minute est finie.
	for i in 9:
		_end_turns_until_next(_sorcerer)
	assert_int(_state.round).is_equal(10)
	assert_bool(_is_active()).is_true()
	_end_turns_until_next(_sorcerer)
	assert_int(_state.round).is_equal(11)
	assert_bool(_is_active()).is_false()


func test_it_is_recorded_and_read_back() -> void:
	_fight()
	var entry := InnateSorceryAction.new(_sorcerer).to_dict()
	assert_dict(entry).is_equal({"type": "innate_sorcery"})
	assert_object(CombatRecord.action_from_dict(_state, _sorcerer, entry)).is_instanceof(InnateSorceryAction)
