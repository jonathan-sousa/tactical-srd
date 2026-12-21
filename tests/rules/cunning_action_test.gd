## Ruse (Roublard niveau 2, SRD « Cunning Action ») : « On your turn, you
## can take one of the following actions as a Bonus Action: Dash,
## Disengage, or Hide. » Alaina au niveau 2, un gobelin à son contact.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _alaina: Combatant
var _goblin: Combatant


func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(3, 2)])
	var party: Array[CharacterDef] = [LevelTwo.alaina_lvl2()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 1]))
	_alaina = _state.combatants[0]
	_goblin = _state.combatants[1]
	assert_object(_state.active()).is_same(_alaina)


func test_alaina_has_cunning_action_at_level_two() -> void:
	assert_bool(LevelTwo.alaina_lvl2().has_feature(Feature.CUNNING_ACTION)).is_true()
	assert_bool(Fixtures.alaina_lvl1().has_feature(Feature.CUNNING_ACTION)).is_false()


func test_dash_disengage_and_hide_but_not_dodge() -> void:
	assert_bool(Features.allows_bonus_action(_alaina, StandardAction.DASH)).is_true()
	assert_bool(Features.allows_bonus_action(_alaina, StandardAction.DISENGAGE)).is_true()
	assert_bool(Features.allows_bonus_action(_alaina, HideAction.ID)).is_true()
	assert_bool(Features.allows_bonus_action(_alaina, StandardAction.DODGE)).is_false()
	assert_str(StandardAction.new(_alaina, StandardAction.DODGE, true).validate(_state)).is_equal(
		Action.FEATURE_UNAVAILABLE
	)


func test_bonus_dash_keeps_the_action() -> void:
	var speed := Movement.speed_in_squares(_state, _alaina)
	var events := _run(StandardAction.new(_alaina, StandardAction.DASH, true))
	assert_int(_state.movement_left).is_equal(speed * 2)
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()
	# L'événement nomme la capacité qui donne l'action bonus.
	assert_str((events[0] as ActionTakenEvent).bonus_action_feature.id).is_equal(Feature.CUNNING_ACTION)


## Foncer deux fois : par l'action bonus, puis par l'action du tour.
func test_dash_twice() -> void:
	var speed := Movement.speed_in_squares(_state, _alaina)
	_run(StandardAction.new(_alaina, StandardAction.DASH, true))
	_run(StandardAction.new(_alaina, StandardAction.DASH))
	assert_int(_state.movement_left).is_equal(speed * 3)


func test_bonus_disengage() -> void:
	_run(StandardAction.new(_alaina, StandardAction.DISENGAGE, true))
	assert_bool(Effects.has_effect(_state, _alaina, Effect.DISENGAGED)).is_true()
	assert_str(StandardAction.new(_alaina, StandardAction.DASH, true).validate(_state)).is_equal(
		Action.BONUS_ACTION_ALREADY_USED
	)


func test_bonus_hide_needs_to_be_out_of_sight() -> void:
	assert_str(HideAction.new(_alaina, true).validate(_state)).is_equal(Action.SEEN_BY_ENEMY)
