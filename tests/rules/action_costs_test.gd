## Ce que coûte chaque action dans le tour (Action.cost), d'après le SRD :
## « Actions », « Bonus Action », « Reactions », « Movement », « Ready »,
## « Utilize » et les capacités qui le précisent (Second Wind, Nimble Escape).
## La barre de commandes affiche ce coût, elle ne le décide pas.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _goblin: Combatant


## Guerrier en (3,3), Gobelin au contact en (4,3) ; le Guerrier commence.
func before_test() -> void:
	var cells: Array[Vector2i] = [Vector2i(4, 3)]
	_state = Fixtures.solo_combat(Fixtures.encounter(Vector2i(12, 8), Vector2i(3, 3), cells), Fixtures.bare_fighter())
	_state.start(FixedDice.new([10, 5]))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]


func after_test() -> void:
	_state.release()


func _cost(action: Action) -> Action.Cost:
	return action.cost(_state)


func test_actions_take_the_action() -> void:
	var greatsword := _fighter.definition.weapons[0]
	var actions: Array[Action] = [
		AttackAction.new(_fighter, _goblin),
		StandardAction.new(_fighter, StandardAction.DASH),
		StandardAction.new(_fighter, StandardAction.DISENGAGE),
		StandardAction.new(_fighter, StandardAction.DODGE),
		SearchAction.new(_fighter),
		HideAction.new(_fighter),
		HelpAction.new(_fighter, _goblin),
		StudyAction.new(_fighter, _goblin),
		InfluenceAction.new(_fighter, _goblin, &"intimidation"),
		MagicAction.new(_fighter, Fixtures.wand_of_magic_missiles(), 1, []),
		EscapeGrappleAction.new(_fighter),
		ReadyAction.new(_fighter, AttackAction.ID, ReadyAction.ADJACENT, greatsword),
		UnarmedStrikeAction.new(_fighter, _goblin, UnarmedStrikeAction.Mode.GRAPPLE),
	]
	for action in actions:
		var message := "%s : action attendue" % (action.get_script() as Script).get_global_name()
		assert_int(_cost(action)).override_failure_message(message).is_equal(Action.Cost.ACTION)


func test_bonus_actions_cost_the_bonus_action() -> void:
	var off_hand := AttackAction.new(_fighter, _goblin, Fixtures.dagger())
	off_hand.off_hand = true
	assert_int(_cost(off_hand)).is_equal(Action.Cost.BONUS_ACTION)
	assert_int(_cost(SecondWindAction.new(_fighter))).is_equal(Action.Cost.BONUS_ACTION)
	# Nimble Escape : Se désengager ou se cacher par une action bonus.
	assert_int(_cost(StandardAction.new(_goblin, StandardAction.DISENGAGE, true))).is_equal(Action.Cost.BONUS_ACTION)
	assert_int(_cost(HideAction.new(_goblin, true))).is_equal(Action.Cost.BONUS_ACTION)


func test_reactions_and_triggered_actions_cost_the_reaction() -> void:
	assert_int(_cost(OpportunityAttackAction.new(_fighter))).is_equal(Action.Cost.REACTION)
	assert_int(_cost(UnarmedStrikeAction.reaction(_fighter, UnarmedStrikeAction.Mode.SHOVE))).is_equal(
		Action.Cost.REACTION
	)
	var response := AttackAction.new(_fighter, _goblin)
	assert_int(_cost(TriggerReadiedAction.new(_fighter, response))).is_equal(Action.Cost.REACTION)
	# Une action préparée qui se déclenche prend la réaction, quelle qu'elle soit.
	response.readied = true
	assert_int(_cost(response)).is_equal(Action.Cost.REACTION)
	assert_int(_cost(MoveAction.readied_move(_fighter, Vector2i(2, 3)))).is_equal(Action.Cost.REACTION)


func test_moving_and_standing_up_cost_movement() -> void:
	assert_int(_cost(MoveAction.new(_fighter, Vector2i(2, 3)))).is_equal(Action.Cost.MOVEMENT)
	assert_int(_cost(StandUpAction.new(_fighter))).is_equal(Action.Cost.MOVEMENT)


func test_free_gestures_and_answers() -> void:
	var actions: Array[Action] = [
		EndTurnAction.new(_fighter),
		SetLethalAction.new(_fighter, false),
		ReleaseGrappleAction.new(_fighter, _goblin),
		DeclineReactionAction.new(_fighter),
		UseInspirationAction.new(_fighter),
	]
	for action in actions:
		var message := "%s : gratuit attendu" % (action.get_script() as Script).get_global_name()
		assert_int(_cost(action)).override_failure_message(message).is_equal(Action.Cost.FREE)


## SRD « Utilize » : la première interaction avec un objet est gratuite, la
## suivante prend l'action Utiliser.
func test_a_second_object_interaction_takes_the_action() -> void:
	var draw := InteractAction.draw(_fighter, Fixtures.javelin())
	assert_int(_cost(draw)).is_equal(Action.Cost.FREE)
	_state.object_interaction_used = true
	assert_int(_cost(draw)).is_equal(Action.Cost.ACTION)
