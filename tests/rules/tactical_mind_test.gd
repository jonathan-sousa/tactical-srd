## Esprit tactique (Guerrier niveau 2, SRD « Tactical Mind ») : « When you
## fail an ability check, you can expend a use of your Second Wind to push
## yourself toward success. Rather than regaining Hit Points, you roll 1d10
## and add the number rolled to the ability check, potentially turning it
## into a success. If the check still fails, this use of Second Wind isn't
## expended. » En combat (TacticalMindWindow) et dans le récit (StoryTest).
## Rollo au niveau 2 : Athlétisme +5.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")


func _rollo() -> CharacterDef:
	return LevelTwo.rollo_lvl2()


## Un test d'Athlétisme de Rollo en combat, contre `dc`, dés `rolls` ; la
## décision reste ouverte, s'il y en a une.
func _combat_check(dc: int, rolls: Array) -> D20Test:
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	_state = Fixtures.solo_combat(encounter, _rollo())
	var combatant := _state.combatants[0]
	var test := D20Test.new(combatant, D20Test.Kind.ABILITY_CHECK, CharacterDef.ATHLETICS, Dice.RollMode.NORMAL, 5, dc)
	test.finish = func(_rolled: D20Test, _dice: Dice) -> Array[CombatEvent]: return []
	D20Tests.roll(_state, test, _dice(rolls))
	return test


func _rollo_in_combat() -> Combatant:
	return _state.combatants[0]


func test_rollo_has_tactical_mind_at_level_two() -> void:
	assert_bool(_rollo().has_feature(Feature.TACTICAL_MIND)).is_true()
	assert_bool(Fixtures.rollo_lvl1().has_feature(Feature.TACTICAL_MIND)).is_false()


## 5 + 5 = 10 contre DD 15 : raté ; 1d10 = 7, 17 : réussi, Second souffle
## dépensé.
func test_a_failed_check_offers_a_d10_that_spends_second_wind_on_success() -> void:
	var test := _combat_check(15, [5])
	assert_object(_state.pending).is_instanceof(TacticalMindWindow)
	var events := _run(UseTacticalMindAction.new(_rollo_in_combat()), [7])
	assert_bool(test.is_success()).is_true()
	assert_int(test.total()).is_equal(17)
	assert_int(test.tactical_mind_roll).is_equal(7)
	assert_int(_rollo_in_combat().uses_left(Feature.SECOND_WIND)).is_equal(1)
	var used := _events_of(events, TacticalMindUsedEvent)[0] as TacticalMindUsedEvent
	assert_int(used.roll).is_equal(7)
	assert_bool(used.spent).is_true()
	assert_object(_state.pending).is_null()


## Toujours raté : Second souffle n'est pas dépensé.
func test_a_check_that_still_fails_keeps_second_wind() -> void:
	var test := _combat_check(20, [5])
	_run(UseTacticalMindAction.new(_rollo_in_combat()), [2])
	assert_bool(test.is_success()).is_false()
	assert_int(_rollo_in_combat().uses_left(Feature.SECOND_WIND)).is_equal(2)


func test_it_can_be_declined() -> void:
	var test := _combat_check(15, [5])
	_run(DeclineTacticalMindAction.new(_rollo_in_combat()))
	assert_bool(test.is_success()).is_false()
	assert_int(test.tactical_mind_roll).is_equal(0)
	assert_object(_state.pending).is_null()


## Rien à proposer : un test réussi, sans Second souffle, ou qui n'est pas
## un test de caractéristique (attaque, sauvegarde).
func test_only_a_failed_ability_check_with_second_wind_left() -> void:
	_combat_check(10, [5])
	assert_object(_state.pending).is_null()
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	_state = Fixtures.solo_combat(encounter, _rollo())
	var feature := _rollo().feature(Feature.TACTICAL_MIND)
	var save := D20Test.new(
		_rollo_in_combat(), D20Test.Kind.SAVING_THROW, D20Test.STRENGTH_SAVE, Dice.RollMode.NORMAL, 3, 15
	)
	save.roll = _dice([5]).roll_d20(Dice.RollMode.NORMAL)
	assert_object(feature.d20_decision(_state, save)).is_null()
	var check := D20Test.new(
		_rollo_in_combat(), D20Test.Kind.ABILITY_CHECK, CharacterDef.ATHLETICS, Dice.RollMode.NORMAL, 5, 15
	)
	check.roll = _dice([5]).roll_d20(Dice.RollMode.NORMAL)
	assert_object(feature.d20_decision(_state, check)).is_not_null()
	_rollo_in_combat().resources[Feature.SECOND_WIND] = 0
	assert_object(feature.d20_decision(_state, check)).is_null()


## L'IA et « Décider pour moi » ajoutent le d10 : il ne coûte rien s'il ne
## suffit pas.
func test_the_ai_and_the_automatic_answer_use_it() -> void:
	_combat_check(15, [5])
	assert_object(EnemyAI.decide(_state)).is_instanceof(UseTacticalMindAction)
	assert_object(_state.pending.automatic_answer()).is_instanceof(UseTacticalMindAction)


func test_its_answers_are_written_and_read_back() -> void:
	_combat_check(15, [5])
	var use := UseTacticalMindAction.new(_rollo_in_combat()).to_dict()
	assert_object(UseTacticalMindAction.from_dict(_state, _rollo_in_combat(), use)).is_instanceof(UseTacticalMindAction)
	var decline := DeclineTacticalMindAction.new(_rollo_in_combat()).to_dict()
	assert_object(DeclineTacticalMindAction.from_dict(_state, _rollo_in_combat(), decline)).is_instanceof(
		DeclineTacticalMindAction
	)


# --- Dans le récit ---------------------------------------------------------------


func test_in_the_story_a_failed_check_asks_and_spends_second_wind_on_success() -> void:
	var definition := _rollo()
	var member := PartyMember.fresh(definition)
	var check := StoryTest.skill_check(member, definition, CharacterDef.ATHLETICS, 15, false, _dice([5]))
	assert_int(check.question).is_equal(StoryTest.Question.TACTICAL_MIND)
	check.answer(true, _dice([7]))
	assert_bool(check.is_done()).is_true()
	assert_bool(check.is_success()).is_true()
	assert_int(check.test.tactical_mind_roll).is_equal(7)
	assert_int(member.resources[Feature.SECOND_WIND]).is_equal(1)


func test_in_the_story_a_check_that_still_fails_keeps_second_wind() -> void:
	var definition := _rollo()
	var member := PartyMember.fresh(definition)
	var check := StoryTest.skill_check(member, definition, CharacterDef.ATHLETICS, 20, false, _dice([5]))
	check.answer(true, _dice([2]))
	assert_bool(check.is_success()).is_false()
	assert_int(member.resources[Feature.SECOND_WIND]).is_equal(2)


## Pas sur un jet de sauvegarde : ce n'est pas un test de caractéristique.
func test_in_the_story_a_saving_throw_does_not_ask() -> void:
	var definition := _rollo()
	var member := PartyMember.fresh(definition)
	var check := StoryTest.saving_throw(member, definition, Abilities.Ability.DEXTERITY, 20, _dice([5]))
	assert_bool(check.is_done()).is_true()
