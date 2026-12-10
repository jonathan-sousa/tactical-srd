## Scène de combat : le glossaire branché sur l'écran (cases de coût, fiche
## du personnage, bulle d'une action, journal).
extends "res://tests/helpers/combat_scene_suite.gd"


func before_test() -> void:
	super()
	GlossaryLayer.open_delay = 0.0
	GlossaryLayer.close_delay = 0.0


func after_test() -> void:
	GlossaryLayer.close_all()
	GlossaryLayer.open_delay = GlossaryLayer.OPEN_DELAY
	GlossaryLayer.close_delay = GlossaryLayer.CLOSE_DELAY
	GlossaryLayer.pointer_override = Vector2.INF
	super()


func test_a_cost_box_of_the_menu_opens_its_entry() -> void:
	await _start(FIGHTER_FIRST)
	_command_menu().actions_button.pressed.emit()
	await _runner.simulate_frames(1)
	var box: CostBox = _action_button(StandardAction.DASH).get_node("Right/CostBox")
	GlossaryLayer.pointer_override = box.get_global_rect().get_center()
	box.mouse_entered.emit()
	await _runner.simulate_frames(2)
	assert_array(GlossaryLayer.open_ids()).is_equal([&"action"])
	box.mouse_exited.emit()
	GlossaryLayer.pointer_override = Vector2(1, 1)
	await _runner.simulate_frames(2)
	assert_bool(GlossaryLayer.is_open()).is_false()


func test_the_turn_budget_opens_the_entry_of_each_box() -> void:
	await _start(FIGHTER_FIRST)
	var budget := _budget()
	var rects := budget.cost_rects()
	for cost: Action.Cost in rects:
		var motion := InputEventMouseMotion.new()
		motion.position = rects[cost].get_center()
		GlossaryLayer.pointer_override = budget.global_position + motion.position
		budget._gui_input(motion)
		await _runner.simulate_frames(2)
		assert_array(GlossaryLayer.open_ids()).is_equal([CostBox.GLOSSARY_IDS[cost]])


func test_the_character_sheet_links_its_rules_words() -> void:
	await _start(FIGHTER_FIRST)
	var hp: RichTextLabel = _scene.get_node("%HpLabel")
	assert_str(hp.text).contains("[url=hit_points]").contains("[url=armor_class]")
	assert_str(hp.get_parsed_text()).not_contains("[url")


## La souris quitte la ligne pour aller lire sa bulle : la bulle reste tant
## que la souris est dessus, puis se cache quand elle en part.
func test_an_action_tip_stays_open_while_the_mouse_is_on_it() -> void:
	await _start(FIGHTER_FIRST)
	_command_menu().actions_button.pressed.emit()
	await _runner.simulate_frames(1)
	var row := _action_button(HideAction.ID)
	_action_bar()._on_action_hovered(HideAction.ID, row)
	await _runner.simulate_frames(2)
	var tip := _action_tip()
	tip.linger = 0.0
	GlossaryLayer.pointer_override = tip.get_global_rect().get_center()
	_action_bar()._on_action_unhovered(row)
	await _runner.simulate_frames(3)
	assert_bool(tip.visible).is_true()
	GlossaryLayer.pointer_override = Vector2(1, 1)
	await _runner.simulate_frames(2)
	assert_bool(tip.visible).is_false()


## Le journal lit le BBCode des liens (rien ne s'affiche entre crochets), et
## un crochet du texte reste un crochet.
func test_the_log_links_words_without_showing_tags() -> void:
	await _start(FIGHTER_FIRST)
	var journal: CombatLog = _scene.get_node("%CombatLog")
	journal.add_line("Lia attaque avec avantage [test].")
	var shown := journal.get_parsed_text()
	assert_str(shown).contains("Lia attaque avec avantage [test].")
	assert_str(shown).not_contains("[url")
