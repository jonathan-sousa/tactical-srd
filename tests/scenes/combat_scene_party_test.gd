## Scène de combat : groupe de plusieurs personnages, initiative, carte de jet.
extends "res://tests/helpers/combat_scene_suite.gd"


func test_party_members_take_turns_under_the_players_command() -> void:
	await _start_party()
	var party := _state().party()
	assert_int(party.size()).is_equal(2)
	assert_object(_scene.session.player).is_same(party[0])
	# Plus de liste du groupe : les PV des héros sont sur leurs pastilles.
	assert_bool("_party_list" in _scene).is_false()
	assert_str(_initiative_bar().chip_of(party[1]).status).is_equal("12 / 12")

	_flows().on_end_turn_pressed()
	await _settle()
	assert_object(_state().active()).is_same(party[1])
	assert_object(_scene.session.player).is_same(party[1])

	# Le gobelin joue (il approche), puis la main revient au premier.
	_flows().on_end_turn_pressed()
	await _settle()
	assert_int(_state().round).is_equal(2)
	assert_object(_state().active()).is_same(party[0])
	assert_object(_scene.session.player).is_same(party[0])


func test_clicking_past_an_ally_walks_through_it() -> void:
	await _start_party()
	var party := _state().party()
	_flows().on_cell_clicked(Vector2i(1, 0))
	await _runner.simulate_frames(1)
	assert_that(party[0].cell).is_equal(Vector2i(0, 0))
	_flows().on_cell_clicked(Vector2i(2, 0))
	await _settle()
	assert_that(party[0].cell).is_equal(Vector2i(2, 0))


func test_initiative_bar_has_a_chip_per_combatant_in_turn_order() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _initiative_bar()
	var fighter_chip := bar.chip_of(_fighter())
	var goblin_chip := bar.chip_of(_goblin())
	assert_object(fighter_chip).is_not_null()
	assert_int(fighter_chip.get_index()).is_less(goblin_chip.get_index())
	# Deux combattants : les pastilles à leur plus large, pas davantage.
	assert_float(fighter_chip.size.x).is_equal_approx(InitiativeBar.CHIP_WIDTH, 1.0)
	assert_bool(fighter_chip.active).is_true()
	assert_bool(goblin_chip.active).is_false()
	assert_str(fighter_chip.status).is_equal("12 / 12")
	# PV ennemis approximatifs (réglage par défaut).
	assert_str(goblin_chip.status).is_equal("Indemne")
	# Mourant, puis mort : l'état prime sur les PV.
	_fighter().hp = 0
	_fighter().death_save_failures = 1
	_goblin().dead = true
	_hud().refresh()
	assert_str(fighter_chip.status).is_equal("Mourant")
	assert_bool(fighter_chip.alarming).is_true()
	assert_str(goblin_chip.status).is_equal("Mort")


func test_hovering_a_chip_highlights_its_token() -> void:
	await _start(FIGHTER_FIRST)
	var chip := _initiative_bar().chip_of(_goblin())
	chip.mouse_entered.emit()
	await _runner.simulate_frames(2)
	var tokens: Dictionary = _scene.session.tokens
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
	assert_bool(_scene.session.sheet.visible).is_true()


func test_roll_card_shows_the_players_hit() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	var card := _roll_card()
	assert_bool(card.visible).is_true()
	assert_int(card.content.mood).is_equal(RollCardContent.Mood.GOOD)
	assert_array(card.content.dice).is_equal([15])
	assert_str(card.stamp()).is_equal(RollCardTexts.HIT)
	assert_array(Array(card.bonus_lines())).is_equal(["+ 3 Force", "+ 2 maîtrise"])
	assert_str(card.detail()).contains("dégâts")


## L'animation ne retient pas le combat, et un clic la passe.
func test_a_click_skips_the_roll_card_animation() -> void:
	await _start(FIGHTER_FIRST)
	await _events().play(
		[HideAttemptedEvent.new(_goblin(), D20Roll.new(Dice.RollMode.NORMAL, [15], 15), 6, true, null)]
	)
	var card := _roll_card()
	assert_bool(card.is_animating()).is_true()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	card._gui_input(click)
	assert_bool(card.is_animating()).is_false()
	assert_str(card.stamp()).is_equal(RollCardTexts.SUCCESS)


func test_roll_card_reads_from_the_players_side() -> void:
	await _start(FIGHTER_FIRST)
	# Le gobelin se cache : mauvais pour le joueur ; il rate : bon.
	await _events().play(
		[HideAttemptedEvent.new(_goblin(), D20Roll.new(Dice.RollMode.NORMAL, [15], 15), 6, true, null)]
	)
	assert_int(_roll_card().content.mood).is_equal(RollCardContent.Mood.BAD)
	await _events().play([HideAttemptedEvent.new(_goblin(), D20Roll.new(Dice.RollMode.NORMAL, [2], 2), 6, false, null)])
	assert_int(_roll_card().content.mood).is_equal(RollCardContent.Mood.GOOD)
	assert_str(_roll_card().stamp()).is_equal(RollCardTexts.FAILURE)


func test_alert_asks_before_the_first_turn_and_swaps_on_yes() -> void:
	# Initiative : Guerrier 2 (+1), Roublard 15 (+5), gobelin 1 (+2).
	await _start_party([&"fighter_lvl1", &"rogue_lvl1"], [2, 15, 1])
	assert_bool(_reaction_panel().visible).is_true()
	var question: RichTextLabel = _scene.get_node("%DecisionQuestionLabel")
	assert_str(question.get_parsed_text()).contains("Alert")
	var party := _state().party()
	(_scene.get_node("%DecisionYesButton") as Button).pressed.emit()
	await _settle()
	# Le Guerrier prend le 20 du Roublard et joue en premier.
	assert_object(_state().active()).is_same(party[0])
	assert_object(_state().initiative[0].combatant).is_same(party[0])


func test_alert_declined_keeps_the_rogue_first() -> void:
	# Initiative : Guerrier 2 (+1), Roublard 15 (+5), gobelin 1 (+2).
	await _start_party([&"fighter_lvl1", &"rogue_lvl1"], [2, 15, 1])
	(_scene.get_node("%DecisionNoButton") as Button).pressed.emit()
	await _settle()
	assert_object(_state().active()).is_same(_state().party()[1])
	assert_object(_scene.session.player).is_same(_state().party()[1])


func test_clicking_a_dying_ally_next_to_you_stabilizes_it() -> void:
	# Médecine : 15 + 1 contre DD 10.
	await _start_party([&"fighter_lvl1", &"fighter_lvl1"], [20, 15, 1, 15])
	var party := _state().party()
	party[1].hp = 0
	_flows().on_cell_clicked(Vector2i(1, 0))
	await _settle()
	assert_bool(party[1].stable).is_true()
	assert_bool(_state().action_used).is_true()


func test_help_button_then_a_click_distracts_an_enemy_in_reach() -> void:
	await _start_party()
	var goblin := _state().combatants[2]
	goblin.cell = Vector2i(0, 1)
	var token: TokenView = _scene.session.tokens[goblin]
	token.cell = goblin.cell
	# Deux cibles : le gobelin (distraire) et l'autre Guerrier, en vue
	# (aider à un test). On désigne le gobelin.
	_flows().on_action_pressed(HelpAction.ID)
	await _settle()
	assert_str(_hint()).is_equal(Texts.HELP_ARMED_HINT)
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_bool(Effects.has_effect(_state(), goblin, Effect.HELPED)).is_true()


func test_helping_a_standing_ally_asks_the_skill_in_the_bar() -> void:
	await _start_party()
	var party := _state().party()
	var menu := _command_menu()
	# Seule cible : l'autre Guerrier, en vue. La barre demande la compétence.
	_flows().on_action_pressed(HelpAction.ID)
	await _runner.simulate_frames(2)
	assert_bool(menu.is_choosing()).is_true()
	assert_str(_hint()).is_equal(PromptTexts.assist_prompt(party[1]))
	var skills := menu.choice_buttons()
	assert_str(skills[0].text).is_equal(Texts.SKILL_NAMES[CharacterDef.PERCEPTION])
	# 2 : Discrétion.
	_runner.simulate_key_pressed(KEY_2)
	await _settle()
	assert_bool(menu.is_choosing()).is_false()
	assert_bool(_state().action_used).is_true()
	assert_object(Effects.assist_for(_state(), party[1], CharacterDef.STEALTH)).is_not_null()
	assert_str((_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()).contains(
		Texts.SKILL_NAMES[CharacterDef.STEALTH]
	)


func test_step_by_step_waits_for_space_before_each_enemy_action() -> void:
	Settings.combat_speed = Settings.CombatSpeed.STEP
	# Le gobelin commence ; une petite pause, puis l'attente du joueur.
	await _start(GOBLIN_FIRST + [10, 10, 10], 0.01)
	for _frame: int in 60:
		await _runner.simulate_frames(1, 20)
		if _scene.awaiting_step:
			break
	assert_bool(_scene.awaiting_step).is_true()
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
		if PlayerOptions.is_player_turn(_scene.session):
			break
		if _scene.awaiting_step:
			_runner.simulate_key_pressed(KEY_SPACE)
		await _runner.simulate_frames(10, 20)
	assert_bool(PlayerOptions.is_player_turn(_scene.session)).is_true()


## Avant d'agir, l'ennemi annonce ce qu'il va faire : le bandeau le dit,
## et le pion qui joue a son onde.
func test_the_enemy_announces_its_action_before_playing_it() -> void:
	Settings.combat_speed = Settings.CombatSpeed.STEP
	await _start(GOBLIN_FIRST + [10, 10, 10], 0.01)
	for _frame: int in 60:
		await _runner.simulate_frames(1, 20)
		if _scene.awaiting_step:
			break
	var banner: TurnBanner = _scene.get_node("%TurnBanner")
	assert_str(banner.title()).is_equal(TurnTexts.turn_title(_goblin()))
	# L'anneau dentelé dit le camp, sans le rouge.
	assert_bool(banner.shows_enemy()).is_true()
	assert_str(banner.intent()).is_not_empty()
	assert_bool(_scene.session.tokens[_goblin()].active).is_true()
	Settings.combat_speed = Settings.CombatSpeed.FAST
	for _i: int in 10:
		if PlayerOptions.is_player_turn(_scene.session):
			break
		if _scene.awaiting_step:
			_runner.simulate_key_pressed(KEY_SPACE)
		await _runner.simulate_frames(10, 20)
	# Au tour du joueur : plus de cible annoncée, le bandeau change de nom.
	assert_array(_scene.session.board.intent_cells).is_empty()
	assert_str(banner.title()).is_equal(TurnTexts.turn_title(_fighter()))
	assert_bool(banner.shows_enemy()).is_false()


func test_the_pace_scales_the_enemy_pause() -> void:
	Settings.combat_speed = Settings.CombatSpeed.SLOW
	assert_float(Settings.pace()).is_equal(3.0)
	Settings.combat_speed = Settings.CombatSpeed.FAST
	assert_float(Settings.pace()).is_equal(1.0)


## Ticket de la session de test Q2 : à 1280 × 720, les douze combattants de la
## presse élargissaient la barre d'initiative au-delà de l'écran, et le HUD
## débordait (les questions de réaction n'étaient plus visibles).
func test_a_crowded_encounter_fits_the_base_width() -> void:
	var party_ids: Array[StringName] = [&"thorgrim_lvl1", &"rollo_lvl1", &"alaina_lvl1", &"malevir_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = DataRegistry.load_from().encounter(&"press_gang")
	_scene.party_ids = party_ids
	_scene.dice = Dice.seeded(1)
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()
	assert_int(_state().combatants.size()).is_equal(12)
	var root := _scene.get_node("Hud/Root") as Control
	var base_width := float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	assert_float(root.get_combined_minimum_size().x).is_less_equal(base_width)
	# Ticket #180 : un nouvel ordre (l'échange d'Alert) refait les pastilles.
	# Les anciennes, encore dans la barre jusqu'à leur libération, la
	# doublaient, et elle restait ensuite à cette largeur.
	var bar := _initiative_bar()
	bar.set_order(_state().initiative)
	# Le numéro du round, douze pastilles et le bouche-trou.
	assert_int(bar.get_child_count()).is_equal(14)
	await _runner.simulate_frames(5)
	assert_float(root.get_combined_minimum_size().x).is_less_equal(base_width)
	# La largeur minimale de la barre ne dépend pas de la place reçue.
	var chips := 12
	var separation := float(bar.get_theme_constant(&"separation"))
	assert_float(bar.get_combined_minimum_size().x).is_less_equal(
		(InitiativeBar.MIN_CHIP_WIDTH + separation) * chips + 100.0
	)


## Ticket #183 : une longue page du menu (les actions du Roublard, avec
## Chercher et Ramasser) grandissait le panneau de gauche et poussait tout
## l'écran vers le haut. Elle défile désormais dans son panneau.
func test_a_long_menu_page_scrolls_inside_the_panel() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	var row: Button = null
	for i in 20:
		row = Button.new()
		row.text = "Ligne %d" % i
		menu.add_action(row, CommandMenu.Category.ACTIONS, null, "")
	menu.open_page(CommandMenu.Category.ACTIONS)
	await _runner.simulate_frames(3)
	var root := _scene.get_node("Hud/Root") as Control
	var base_height := float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	assert_float(root.get_combined_minimum_size().y).is_less_equal(base_height)
	assert_float((_scene.get_node("%InitiativeBar") as Control).global_position.y).is_greater_equal(0.0)
	# La dernière ligne reste à portée : elle est dans un défilement.
	assert_bool(menu.is_in_page(row)).is_true()
	assert_object(row.get_parent().get_parent()).is_instanceof(ScrollContainer)
