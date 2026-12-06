## Chaque décision en suspens (rules/decisions/*_window.gd) sait répondre
## seule : décliner, répondre pour l'IA, et, si un réglage d'options peut
## répondre à la place du joueur, donner la réponse de ce réglage. Ces
## réponses doivent être acceptées par la décision qu'elles visent : sinon
## le simulateur ou l'IA resteraient bloqués.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")
const DECISIONS_DIR := "res://rules/decisions/"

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
	_state.pending = null
	_state.release()


## Une fenêtre de chaque sorte, chacune ouverte pour le Guerrier.
func _windows() -> Array[PendingDecision]:
	var no_path: Array[Vector2i] = []
	var no_one: Array[Combatant] = []
	var tied: Array[Combatant] = [_fighter, _goblin]
	var test := D20Test.new(_fighter, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, 0, 15)
	test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	var greatsword := _fighter.definition.weapons[0]
	var plan := ReadiedPlan.new(_fighter, AttackAction.ID, ReadyAction.ADJACENT, greatsword)
	var result := AttackResult.new()
	result.attacker = _fighter
	result.target = _goblin
	result.weapon = greatsword
	var expression := DiceExpression.new(2, 6)
	var low := DiceRoll.new(expression, [1, 2] as Array[int])
	var high := DiceRoll.new(expression, [5, 6] as Array[int])
	var resume := func(_kept: DiceRoll, _dice: Dice) -> Array[CombatEvent]: return []
	var reaction := ReactionWindow.new(_fighter, _goblin, no_path, no_one)
	reaction.weapon = OpportunityAttacks.opportunity_weapon(_state, _fighter)
	var inspiration := InspirationWindow.new(_fighter)
	inspiration.test = test
	return [
		reaction,
		ReadyWindow.new(_fighter, _goblin, plan, null),
		ShoveWindow.new(_fighter, _goblin, Vector2i(5, 3), null),
		LuckWindow.new(test, Fixtures.rogue_lvl1().feature(Feature.HALFLING_LUCK)),
		inspiration,
		SavageAttackerWindow.new(result, low, high, resume, Fixtures.fighter_lvl1().feature(Feature.SAVAGE_ATTACKER)),
		InitiativeTieWindow.new(tied),
		InitiativeSwapWindow.new(_fighter),
	]


func _name(window: PendingDecision) -> String:
	return (window.get_script() as Script).get_global_name()


## La réponse vise cette fenêtre, vient de celui qui décide, et l'état
## l'accepte quand la fenêtre est ouverte.
func _assert_answers(window: PendingDecision, answer: Action, kind: String) -> void:
	var label := "%s.%s" % [_name(window), kind]
	assert_object(answer).override_failure_message(label + " : aucune réponse").is_not_null()
	if answer == null:
		return
	assert_object(answer.answers()).override_failure_message(label + " : vise une autre décision").is_same(
		window.get_script()
	)
	assert_object(answer.actor).override_failure_message(label + " : pas celui qui décide").is_same(window.decider)
	_state.pending = window
	var reason := answer.validate(_state)
	assert_str(reason).override_failure_message("%s : refusée (%s)" % [label, reason]).is_empty()


func test_every_window_is_covered_here() -> void:
	var covered: Array[String] = []
	for window in _windows():
		covered.append(_name(window))
	for file in DirAccess.get_files_at(DECISIONS_DIR):
		if not file.ends_with("_window.gd"):
			continue
		var script := load(DECISIONS_DIR + file) as Script
		var message := "%s n'a pas de cas dans ce test" % file
		assert_bool(covered.has(script.get_global_name())).override_failure_message(message).is_true()


func test_every_window_declines() -> void:
	for window in _windows():
		_assert_answers(window, window.decline(), "decline")


func test_every_window_answers_for_the_ai() -> void:
	for window in _windows():
		_assert_answers(window, window.ai_answer(_state), "ai_answer")


func test_choice_keys_are_option_settings() -> void:
	var keys: Array[String] = []
	for window in _windows():
		var key := window.choice_key()
		if key.is_empty():
			continue
		keys.append(key)
		var message := "%s : réglage %s inconnu" % [_name(window), key]
		assert_bool(Settings.CHOICE_KEYS.has(key)).override_failure_message(message).is_true()
		_assert_answers(window, window.automatic_answer(true), "automatic_answer(true)")
		_assert_answers(window, window.automatic_answer(false), "automatic_answer(false)")
	assert_array(keys).contains_exactly_in_any_order(Settings.CHOICE_KEYS)


func test_automatic_answers() -> void:
	var windows := _windows()
	var reaction := windows[0] as ReactionWindow
	var luck := windows[3] as LuckWindow
	var savage := windows[5] as SavageAttackerWindow
	assert_object(reaction.automatic_answer(true)).is_instanceof(OpportunityAttackAction)
	assert_object(reaction.automatic_answer(false)).is_instanceof(DeclineReactionAction)
	assert_object(luck.automatic_answer(true)).is_instanceof(UseLuckAction)
	assert_object(luck.automatic_answer(false)).is_instanceof(DeclineLuckAction)
	# Toujours ou jamais, l'Attaquant sauvage garde le meilleur des deux jets.
	for always: bool in [true, false]:
		var keep := savage.automatic_answer(always) as KeepDamageRollAction
		assert_int(keep.index).is_equal(1)
