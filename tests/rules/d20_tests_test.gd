## Déroulé d'un test d20 (D20Tests), d'un jet de sauvegarde
## (SavingThrows.roll) et du tirage de l'initiative (Initiative.roll), hors
## des actions qui s'en servent.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _goblin: Combatant
## Ce que la suite du test a reçu : le test, une fois le dé définitif.
var _finished: Array[D20Test] = []


## Guerrier (sans Inspiration héroïque) contre un gobelin, l'initiative
## pas encore tirée.
func _fight(fighter: CharacterDef = Fixtures.bare_fighter()) -> void:
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	_state = Fixtures.solo_combat(encounter, fighter)
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]
	_finished.clear()


func _test(combatant: Combatant, bonus: int, dc: int) -> D20Test:
	var test := D20Test.new(
		combatant, D20Test.Kind.ABILITY_CHECK, CharacterDef.ATHLETICS, Dice.RollMode.NORMAL, bonus, dc
	)
	test.finish = func(rolled: D20Test, _dice: Dice) -> Array[CombatEvent]:
		_finished.append(rolled)
		return []
	return test


# --- D20Tests -------------------------------------------------------------------


func test_the_rest_of_a_test_receives_it_with_its_final_die() -> void:
	_fight()
	var test := _test(_fighter, 3, 12)
	D20Tests.roll(_state, test, _dice([9]))
	assert_int(_finished.size()).is_equal(1)
	assert_object(_finished[0]).is_same(test)
	assert_int(test.roll.natural).is_equal(9)
	assert_bool(test.is_success()).is_true()


func test_an_assist_is_spent_for_advantage() -> void:
	_fight()
	var assist := Effect.new(Effect.ASSISTED, _fighter, _fighter, Effect.Expiry.START_OF_SOURCE_TURN)
	assist.skill = CharacterDef.ATHLETICS
	_state.effects.append(assist)
	var test := _test(_fighter, 0, 10)
	var events := D20Tests.roll(_state, test, _dice([4, 15]))
	assert_bool(_has_event(events, CheckAssistedEvent)).is_true()
	assert_int(test.roll.natural).is_equal(15)
	assert_bool(_state.effects.has(assist)).is_false()


func test_a_one_waits_for_the_halfling_luck() -> void:
	_fight(Fixtures.rogue_lvl1())
	var test := _test(_fighter, 0, 10)
	D20Tests.roll(_state, test, _dice([1]))
	assert_object(_state.pending).is_instanceof(LuckWindow)
	assert_array(_finished).is_empty()


func test_a_failure_waits_for_heroic_inspiration() -> void:
	_fight(Fixtures.fighter_lvl1())
	var test := _test(_fighter, 0, 10)
	D20Tests.roll(_state, test, _dice([5]))
	assert_object(_state.pending).is_instanceof(InspirationWindow)
	# La réponse reprend le test là où il attendait.
	_run(DeclineInspirationAction.new(_fighter))
	assert_object(_finished[0]).is_same(test)


func test_a_success_does_not_wait_for_heroic_inspiration() -> void:
	_fight(Fixtures.fighter_lvl1())
	D20Tests.roll(_state, _test(_fighter, 0, 10), _dice([15]))
	assert_object(_state.pending).is_null()
	assert_int(_finished.size()).is_equal(1)


func test_every_die_waits_for_heroic_inspiration_with_that_setting() -> void:
	_fight(Fixtures.fighter_lvl1())
	_state.inspiration_offer = CombatState.InspirationOffer.ON_EVERY_DIE
	D20Tests.roll(_state, _test(_fighter, 0, 10), _dice([15]))
	assert_object(_state.pending).is_instanceof(InspirationWindow)
	assert_bool(D20Tests.offers_damage_inspiration(_state, _fighter)).is_true()
	_state.inspiration_offer = CombatState.InspirationOffer.ON_FAILURE
	assert_bool(D20Tests.offers_damage_inspiration(_state, _fighter)).is_false()


# --- SavingThrows.roll ----------------------------------------------------------


func test_a_saving_throw_hands_its_success_to_the_rest() -> void:
	_fight()
	var successes: Array[bool] = []
	var then := func(success: bool, _dice: Dice) -> Array[CombatEvent]:
		successes.append(success)
		return []
	var events := SavingThrows.roll(
		_state, _goblin, Abilities.Ability.STRENGTH, 10, UnarmedStrikeAction.SHOVE_ID, _fighter, then, _dice([15])
	)
	var event := events[0] as SavingThrowRolledEvent
	assert_bool(event.success).is_true()
	assert_int(event.roll.natural).is_equal(15)
	assert_array(successes).is_equal([true])


func test_an_unconscious_combatant_fails_its_saving_throw_without_a_die() -> void:
	_fight()
	_goblin.hp = 0
	var successes: Array[bool] = []
	var then := func(success: bool, _dice: Dice) -> Array[CombatEvent]:
		successes.append(success)
		return []
	var events := SavingThrows.roll(
		_state, _goblin, Abilities.Ability.DEXTERITY, 10, UnarmedStrikeAction.SHOVE_ID, _fighter, then, _dice([])
	)
	var event := events[0] as SavingThrowRolledEvent
	assert_bool(event.success).is_false()
	assert_object(event.roll).is_null()
	assert_array(successes).is_equal([false])


# --- Initiative.roll ------------------------------------------------------------


func test_initiative_is_rolled_in_list_order_then_the_first_turn_starts() -> void:
	_fight()
	# Guerrier 5 + 1 = 6, gobelin 10 + 2 = 12.
	var events := Initiative.roll(_state, _dice([5, 10]))
	assert_object(events[0]).is_instanceof(InitiativeRolledEvent)
	assert_object(events[1]).is_instanceof(TurnStartedEvent)
	assert_object(_state.active()).is_same(_goblin)
	assert_int(_state.round).is_equal(1)
	assert_int(_state.turn_count).is_equal(1)


func test_a_tie_between_characters_is_settled_by_the_player() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.bare_fighter()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(8, 8), starts, [Vector2i(5, 5)]), party)
	var first := _state.combatants[0]
	var second := _state.combatants[1]
	assert_array(Initiative.roll(_state, _dice([10, 10, 2]))).is_empty()
	assert_object(_state.pending).is_instanceof(InitiativeTieWindow)
	var events := _run(OrderInitiativeAction.new(first, second))
	assert_object(events[0]).is_instanceof(InitiativeRolledEvent)
	assert_object(_state.active()).is_same(second)
	assert_int(_state.initiative_rank(first)).is_equal(1)
