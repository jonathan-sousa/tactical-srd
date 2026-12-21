## Chaque décision en suspens (rules/decisions/*_window.gd) sait répondre
## seule : décliner, répondre pour l'IA, et, si le jeu peut décider à la
## place du joueur (réglage « Choix pendant les jets »), donner cette réponse. Ces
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
	# Bouclier : le Guerrier touché par un 20 naturel (Bouclier n'y peut rien).
	var hit := AttackResult.new()
	hit.attacker = _goblin
	hit.target = _fighter
	hit.weapon = _goblin.definition.weapons[0]
	hit.target_armor_class = 16
	hit.roll = D20Roll.new(Dice.RollMode.NORMAL, [20], 20)
	hit.hit = true
	hit.critical = true
	var rest_of_attack := func(_result: AttackResult, _dice: Dice) -> Array[CombatEvent]: return []
	return [
		reaction,
		ReadyWindow.new(_fighter, _goblin, plan, null),
		ShoveWindow.new(_fighter, _goblin, Vector2i(5, 3), null),
		LuckWindow.new(test, Fixtures.rogue_lvl1().feature(Feature.HALFLING_LUCK)),
		inspiration,
		SavageAttackerWindow.new(result, low, high, resume, Fixtures.fighter_lvl1().feature(Feature.SAVAGE_ATTACKER)),
		InitiativeTieWindow.new(tied),
		InitiativeSwapWindow.new(_fighter),
		ShieldWindow.new(hit, rest_of_attack),
		TacticalMindWindow.new(test),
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


func test_automatic_answers_are_accepted() -> void:
	var automatic: Array[String] = []
	for window in _windows():
		if not window.has_automatic_answer():
			continue
		automatic.append(_name(window))
		_assert_answers(window, window.automatic_answer(), "automatic_answer")
	# Les choix du réglage ; les autres questions se posent toujours.
	(
		assert_array(automatic)
		. contains_exactly_in_any_order(
			[
				"ReactionWindow",
				"LuckWindow",
				"InspirationWindow",
				"SavageAttackerWindow",
				"ShieldWindow",
				"TacticalMindWindow",
			]
		)
	)


## « Décider pour moi » : frapper, relancer le 1, relancer l'échec, garder
## le meilleur jet.
func test_automatic_answers() -> void:
	var windows := _windows()
	assert_object(windows[0].automatic_answer()).is_instanceof(OpportunityAttackAction)
	assert_object(windows[3].automatic_answer()).is_instanceof(UseLuckAction)
	assert_object(windows[4].automatic_answer()).is_instanceof(UseInspirationAction)
	var keep := windows[5].automatic_answer() as KeepDamageRollAction
	assert_int(keep.index).is_equal(1)


## L'Inspiration n'est pas dépensée sur un test réussi.
func test_automatic_inspiration_keeps_a_success() -> void:
	var inspiration := _windows()[4] as InspirationWindow
	inspiration.test.roll = D20Roll.new(Dice.RollMode.NORMAL, [20], 20)
	assert_object(inspiration.automatic_answer()).is_instanceof(DeclineInspirationAction)
