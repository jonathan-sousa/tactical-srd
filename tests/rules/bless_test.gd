## Bénédiction (SRD « Bless ») et la Concentration généralisée : jusqu'à
## trois créatures à 30 ft ajoutent 1d4 à leurs jets d'attaque et de
## sauvegarde, tant que le lanceur garde sa Concentration, une minute au
## plus.
extends "res://tests/helpers/rules_suite.gd"

var _thorgrim: Combatant
var _fighter: Combatant
var _rogue: Combatant
var _goblin: Combatant


## Thorgrim en (2, 2), le Guerrier en (3, 2), la Roublarde en (2, 3) ; un
## gobelin en (6, 2). Thorgrim joue d'abord, puis le Guerrier, la Roublarde
## et le gobelin.
func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(6, 2)] as Array[Vector2i])
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	Fixtures.remove_feature(rogue, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), fighter, rogue]
	_state = CombatState.create_party(encounter, party)
	_state.start(_dice([20, 15, 10, 2]))
	_thorgrim = _state.combatants[0]
	_fighter = _state.combatants[1]
	_rogue = _state.combatants[2]
	_goblin = _state.combatants[3]
	assert_object(_state.active()).is_same(_thorgrim)


func _bless(targets: Array[Combatant]) -> Array[CombatEvent]:
	return _run(CastSpellAction.new(_thorgrim, _spell(), targets))


func _spell() -> SpellDef:
	for spell in _thorgrim.definition.spells:
		if spell.id == &"bless":
			return spell
	return null


func _party() -> Array[Combatant]:
	return [_thorgrim, _fighter, _rogue]


func test_bless_blesses_up_to_three_creatures_under_concentration() -> void:
	var events := _bless(_party())
	for target in _party():
		assert_bool(Effects.has_effect_from(_state, target, Effect.BLESSED, _thorgrim)).is_true()
	var concentrating := Effects.effect_on(_state, _thorgrim, Effect.CONCENTRATING)
	assert_object(concentrating.spell).is_same(_spell())
	assert_int(_thorgrim.uses_left(Feature.SPELLCASTING)).is_equal(1)
	var cast := _events_of(events, EffectSpellCastEvent)
	assert_int(cast.size()).is_equal(1)
	assert_int((cast[0] as EffectSpellCastEvent).targets.size()).is_equal(3)


func test_targets_are_distinct_within_range_and_at_most_three() -> void:
	var four: Array[Combatant] = [_thorgrim, _fighter, _rogue, _goblin]
	assert_str(CastSpellAction.new(_thorgrim, _spell(), four).validate(_state)).is_equal(Action.INVALID_CHOICE)
	var twice: Array[Combatant] = [_fighter, _fighter]
	assert_str(CastSpellAction.new(_thorgrim, _spell(), twice).validate(_state)).is_equal(Action.INVALID_CHOICE)
	var none: Array[Combatant] = []
	assert_str(CastSpellAction.new(_thorgrim, _spell(), none).validate(_state)).is_equal(Action.INVALID_CHOICE)
	_goblin.cell = Vector2i(10, 2)
	var far: Array[Combatant] = [_goblin]
	assert_str(CastSpellAction.new(_thorgrim, _spell(), far).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	var one: Array[Combatant] = [_fighter]
	assert_str(CastSpellAction.new(_thorgrim, _spell(), one).validate(_state)).is_empty()


func test_a_blessed_attack_adds_a_d4() -> void:
	_bless(_party())
	_end_turns_until(_fighter)
	_goblin.cell = Vector2i(4, 2)
	var weapon := _fighter.melee_weapon()
	var bonus := _fighter.attack_bonus(weapon)
	# d4 : 3, puis le d20 : 14, touché ; puis les dégâts.
	var events := _run(AttackAction.new(_fighter, _goblin, weapon), [3, 14, 1, 1])
	var rolled := _events_of(events, AttackRolledEvent)[0] as AttackRolledEvent
	assert_int(rolled.result.blessing).is_equal(3)
	assert_int(rolled.result.total()).is_equal(14 + bonus + 3)


func test_a_blessed_saving_throw_adds_a_d4() -> void:
	_bless(_party())
	var seen: Array[SavingThrowRolledEvent] = []
	var then := func(_success: bool, _dice: Dice) -> Array[CombatEvent]: return []
	var events := SavingThrows.roll(
		_state, _fighter, Abilities.Ability.WISDOM, 15, AreaSpells.REASON, _goblin, then, _dice([4, 10])
	)
	for event in events:
		if event is SavingThrowRolledEvent:
			seen.append(event)
	assert_int(seen[0].blessing).is_equal(4)
	assert_int(seen[0].total()).is_equal(10 + SavingThrows.bonus(_fighter, Abilities.Ability.WISDOM) + 4)


func test_a_blessed_death_save_adds_a_d4_but_a_natural_1_still_fails_twice() -> void:
	_bless(_party())
	_fighter.hp = 0
	var events := HitPoints.roll_death_save(_state, _fighter, _dice([2, 8]))
	var save := events[0] as DeathSaveRolledEvent
	assert_int(save.blessing).is_equal(2)
	assert_bool(save.success).is_true()
	events = HitPoints.roll_death_save(_state, _fighter, _dice([4, 1]))
	assert_bool((events[0] as DeathSaveRolledEvent).success).is_false()
	assert_int(_fighter.death_save_failures).is_equal(2)


func test_losing_concentration_ends_the_blessing() -> void:
	_bless(_party())
	# 4 dégâts : DD 10. Thorgrim, béni lui aussi : d4 1, d20 2, ratée.
	_state.current_dice = _dice([1, 2])
	var events := HitPoints.apply_damage(_state, _thorgrim, 4, DamageType.Type.SLASHING)
	assert_bool(_has_event(events, ConcentrationLostEvent)).is_true()
	assert_bool(Effects.has_effect(_state, _thorgrim, Effect.CONCENTRATING)).is_false()
	for target in _party():
		assert_bool(Effects.has_effect(_state, target, Effect.BLESSED)).is_false()


func test_the_blessing_ends_when_the_caster_drops() -> void:
	_bless(_party())
	# À 0 PV sans mourir (12 dégâts sur 10 PV) : inconscient.
	var events := HitPoints.apply_damage(_state, _thorgrim, 12, DamageType.Type.SLASHING)
	assert_bool(_thorgrim.is_dying()).is_true()
	var lost := _events_of(events, ConcentrationLostEvent)
	assert_int(lost.size()).is_equal(1)
	assert_object((lost[0] as ConcentrationLostEvent).spell).is_same(_spell())
	assert_bool(Effects.has_effect(_state, _fighter, Effect.BLESSED)).is_false()


func test_the_blessing_lasts_one_minute() -> void:
	_bless(_party())
	for i in 9:
		_end_turns_until_next(_thorgrim)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.BLESSED)).is_true()
	_end_turns_until_next(_thorgrim)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.BLESSED)).is_false()
	assert_bool(Effects.has_effect(_state, _thorgrim, Effect.CONCENTRATING)).is_false()


func test_readying_a_spell_ends_the_blessing() -> void:
	_bless(_party())
	_end_turns_until_next(_thorgrim)
	var bolt: SpellDef = null
	for spell in _thorgrim.definition.spells:
		if spell.id == &"guiding_bolt":
			bolt = spell
	var ready := ReadyAction.new(_thorgrim, CastSpellAction.ID, ReadyAction.IN_RANGE, null, &"", 0, bolt)
	var events := _run(ready)
	var lost := _events_of(events, ConcentrationLostEvent)
	assert_int(lost.size()).is_equal(1)
	assert_str((lost[0] as ConcentrationLostEvent).reason).is_equal(ConcentrationLostEvent.REPLACED)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.BLESSED)).is_false()
	assert_object(Effects.effect_on(_state, _thorgrim, Effect.CONCENTRATING).spell).is_null()


func test_a_blessed_attacker_hits_more_often() -> void:
	var weapon := _fighter.melee_weapon()
	var before := AttackEstimate.of(_state, _fighter, _goblin, weapon).hit_chance
	_bless(_party())
	var after := AttackEstimate.of(_state, _fighter, _goblin, weapon).hit_chance
	assert_float(after - before).is_equal_approx(0.125, 0.001)


func test_the_ai_blesses_itself_and_its_nearest_allies() -> void:
	var action := EnemyAI.next_action(_state, _thorgrim)
	assert_object(action).is_instanceof(CastSpellAction)
	var cast := action as CastSpellAction
	assert_str(cast.spell.id).is_equal(&"bless")
	assert_array(cast.targets).contains_exactly_in_any_order(_party())
