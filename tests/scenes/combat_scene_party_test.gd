## Scène de combat : groupe de plusieurs personnages, initiative, dernier jet.
extends "res://tests/helpers/combat_scene_suite.gd"


func test_party_members_take_turns_under_the_players_command() -> void:
	await _start_party()
	var party := _state().party()
	assert_int(party.size()).is_equal(2)
	assert_object(_scene.get("_player")).is_same(party[0])
	# Plus de liste du groupe : les PV des héros sont sur leurs pastilles.
	assert_bool("_party_list" in _scene).is_false()
	assert_str(_initiative_bar().chip_of(party[1]).status).is_equal("12 / 12")

	_scene.get_node("%ActionFlows").call("on_end_turn_pressed")
	await _settle()
	assert_object(_state().active()).is_same(party[1])
	assert_object(_scene.get("_player")).is_same(party[1])

	# Le gobelin joue (il approche), puis la main revient au premier.
	_scene.get_node("%ActionFlows").call("on_end_turn_pressed")
	await _settle()
	assert_int(_state().round).is_equal(2)
	assert_object(_state().active()).is_same(party[0])
	assert_object(_scene.get("_player")).is_same(party[0])


func test_clicking_past_an_ally_walks_through_it() -> void:
	await _start_party()
	var party := _state().party()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", Vector2i(1, 0))
	await _runner.simulate_frames(1)
	assert_that(party[0].position).is_equal(Vector2i(0, 0))
	_scene.get_node("%ActionFlows").call("on_cell_clicked", Vector2i(2, 0))
	await _settle()
	assert_that(party[0].position).is_equal(Vector2i(2, 0))


func test_initiative_bar_has_a_chip_per_combatant_in_turn_order() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _initiative_bar()
	var fighter_chip := bar.chip_of(_fighter())
	var goblin_chip := bar.chip_of(_goblin())
	assert_object(fighter_chip).is_not_null()
	assert_int(fighter_chip.get_index()).is_less(goblin_chip.get_index())
	assert_bool(fighter_chip.is_active).is_true()
	assert_bool(goblin_chip.is_active).is_false()
	assert_str(fighter_chip.status).is_equal("12 / 12")
	# PV ennemis approximatifs (réglage par défaut).
	assert_str(goblin_chip.status).is_equal("Indemne")
	# Mourant, puis mort : l'état prime sur les PV.
	_fighter().hp = 0
	_fighter().death_save_failures = 1
	_goblin().is_dead = true
	_scene.get_node("%CombatHud").call("refresh")
	assert_str(fighter_chip.status).is_equal("Mourant")
	assert_bool(fighter_chip.alarming).is_true()
	assert_str(goblin_chip.status).is_equal("Mort")


func test_hovering_a_chip_highlights_its_token() -> void:
	await _start(FIGHTER_FIRST)
	var chip := _initiative_bar().chip_of(_goblin())
	chip.mouse_entered.emit()
	await _runner.simulate_frames(2)
	var tokens: Dictionary = _scene.get("_tokens")
	assert_bool((tokens[_goblin()] as TokenView).highlighted).is_true()
	var tip := _action_tip()
	assert_bool(tip.visible).is_true()
	assert_str(tip.text()).contains(_goblin().display_name)
	# Pas la place au-dessus : la bulle passe sous la pastille.
	assert_float(tip.global_position.y).is_greater_equal(chip.get_global_rect().end.y)
	chip.mouse_exited.emit()
	assert_bool((tokens[_goblin()] as TokenView).highlighted).is_false()
	assert_bool(tip.visible).is_false()


func test_right_clicking_a_chip_opens_the_sheet() -> void:
	await _start(FIGHTER_FIRST)
	_initiative_bar().chip_right_clicked.emit(_goblin())
	assert_bool((_scene.get("_sheet") as Control).visible).is_true()


func test_last_roll_shows_the_players_hit() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	_put_goblin_next_to_fighter()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	await _settle()
	assert_bool(_last_roll().visible).is_true()
	assert_int(_last_roll().mood).is_equal(LastRollPanel.Mood.GOOD)
	assert_str(_last_roll().headline()).contains("touché")
	assert_str(_last_roll().detail()).contains("15")


func test_last_roll_reads_from_the_players_side() -> void:
	await _start(FIGHTER_FIRST)
	# Le gobelin se cache : mauvais pour le joueur ; il rate : bon.
	_scene.get_node("%EventPlayer").call("_on_hide_attempted", HideAttemptedEvent.new(_goblin(), 15, 6, true, true))
	assert_int(_last_roll().mood).is_equal(LastRollPanel.Mood.BAD)
	_scene.get_node("%EventPlayer").call("_on_hide_attempted", HideAttemptedEvent.new(_goblin(), 2, 6, false, true))
	assert_int(_last_roll().mood).is_equal(LastRollPanel.Mood.GOOD)
	assert_str(_last_roll().headline()).contains("raté")


func test_alert_asks_before_the_first_turn_and_swaps_on_yes() -> void:
	await _start_fighter_and_rogue()
	assert_bool(_reaction_panel().visible).is_true()
	var question: Label = _scene.get_node("%DecisionQuestionLabel")
	assert_str(question.text).contains("Alert")
	var party := _state().party()
	_scene.get_node("%DecisionYesButton").emit_signal("pressed")
	await _settle()
	# Le Guerrier prend le 20 du Roublard et joue en premier.
	assert_object(_state().active()).is_same(party[0])
	assert_object(_state().initiative[0].combatant).is_same(party[0])


func test_alert_declined_keeps_the_rogue_first() -> void:
	await _start_fighter_and_rogue()
	_scene.get_node("%DecisionNoButton").emit_signal("pressed")
	await _settle()
	assert_object(_state().active()).is_same(_state().party()[1])
	assert_object(_scene.get("_player")).is_same(_state().party()[1])


func test_clicking_a_dying_ally_next_to_you_stabilizes_it() -> void:
	# Médecine : 15 + 1 contre DD 10.
	await _start_two_fighters([15])
	var party := _state().party()
	party[1].hp = 0
	_scene.get_node("%ActionFlows").call("on_cell_clicked", Vector2i(1, 0))
	await _settle()
	assert_bool(party[1].is_stable).is_true()
	assert_bool(_state().action_used).is_true()


func test_help_button_then_a_click_distracts_an_enemy_in_reach() -> void:
	await _start_two_fighters([])
	var goblin := _state().combatants[2]
	goblin.position = Vector2i(0, 1)
	var token: TokenView = _scene.get("_tokens")[goblin]
	token.cell = goblin.position
	# Deux cibles : le gobelin (distraire) et l'autre Guerrier, en vue
	# (aider à un test). On désigne le gobelin.
	_scene.get_node("%ActionFlows").call("on_action_pressed", HelpAction.ID)
	await _settle()
	assert_str(_hint()).is_equal(Texts.HELP_ARMED_HINT)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", goblin.position)
	await _settle()
	assert_bool(Effects.has_effect(_state(), goblin, Effect.HELPED)).is_true()


func test_helping_a_standing_ally_asks_the_skill_in_the_bar() -> void:
	await _start_two_fighters([])
	var party := _state().party()
	var bar := _command_bar()
	# Seule cible : l'autre Guerrier, en vue. La barre demande la compétence.
	_scene.get_node("%ActionFlows").call("on_action_pressed", HelpAction.ID)
	await _runner.simulate_frames(2)
	assert_bool(bar.is_choosing()).is_true()
	assert_str(_hint()).is_equal(LogTexts.assist_prompt(party[1]))
	var skills := bar.choice_buttons()
	assert_str(skills[0].text).is_equal(Texts.SKILL_NAMES[CharacterDef.PERCEPTION])
	# 2 : Discrétion.
	_runner.simulate_key_pressed(KEY_2)
	await _settle()
	assert_bool(bar.is_choosing()).is_false()
	assert_bool(_state().action_used).is_true()
	assert_object(Effects.assist_for(_state(), party[1], CharacterDef.STEALTH)).is_not_null()
	assert_str((_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()).contains(
		Texts.SKILL_NAMES[CharacterDef.STEALTH]
	)


func test_step_by_step_waits_for_space_before_each_enemy_action() -> void:
	Settings.combat_speed = Settings.CombatSpeed.STEP
	# Le gobelin commence ; une petite pause, puis l'attente du joueur.
	await _start(GOBLIN_FIRST + [10, 10, 10, 10, 10, 10], 0.01)
	for _frame: int in 60:
		await _runner.simulate_frames(1, 20)
		if _scene.get("_awaiting_step"):
			break
	assert_bool(_scene.get("_awaiting_step")).is_true()
	assert_str(_hint()).is_equal(Texts.STEP_HINT)
	var turn := _state().turn_count
	# Rien ne bouge tant que le joueur ne continue pas.
	await _runner.simulate_frames(10, 20)
	assert_int(_state().turn_count).is_equal(turn)
	_runner.simulate_key_pressed(KEY_SPACE)
	await _runner.simulate_frames(5, 20)
	Settings.combat_speed = Settings.CombatSpeed.FAST
	# Les attentes suivantes : Espace jusqu'à la main du joueur.
	for _i: int in 10:
		if PlayerOptions.is_player_turn((_scene as CombatController).session):
			break
		if _scene.get("_awaiting_step"):
			_runner.simulate_key_pressed(KEY_SPACE)
		await _runner.simulate_frames(10, 20)
	assert_bool(PlayerOptions.is_player_turn((_scene as CombatController).session)).is_true()


func test_the_pace_scales_the_enemy_pause() -> void:
	Settings.combat_speed = Settings.CombatSpeed.SLOW
	assert_float(Settings.pace()).is_equal(3.0)
	Settings.combat_speed = Settings.CombatSpeed.FAST
	assert_float(Settings.pace()).is_equal(1.0)
