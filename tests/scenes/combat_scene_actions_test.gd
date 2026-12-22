## Scène de combat : menu de commandes et actions du joueur.
extends "res://tests/helpers/combat_scene_suite.gd"

const RecordedGames := preload("res://tests/helpers/recorded_games.gd")


func test_situational_actions_show_only_when_they_apply() -> void:
	await _start(FIGHTER_FIRST)
	for id: StringName in [
		StandUpAction.ID, SearchAction.ID, InteractAction.PICK_UP_ID, EscapeGrappleAction.ID, ReleaseGrappleAction.ID
	]:
		assert_bool(_action_button(id).visible).override_failure_message(str(id)).is_false()
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _fighter(), _fighter(), Effect.Expiry.UNTIL_REMOVED))
	_state().ground.append(GroundItem.new(_fighter().definition.weapons[0], _fighter().cell + Vector2i(1, 0)))
	_hud().refresh()
	assert_bool(_action_button(StandUpAction.ID).visible).is_true()
	assert_bool(_action_button(InteractAction.PICK_UP_ID).visible).is_true()
	# Les actions courantes restent visibles, même impossibles.
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	assert_bool(_action_button(StandardAction.DASH).visible).is_true()
	assert_bool(_action_button(StandardAction.DASH).disabled).is_true()


## gdUnit4 ne fait pas échouer un test sur une erreur du moteur (écrite dans
## la sortie seulement) : celui-ci la guette pendant la mise en place.
func test_starting_a_combat_logs_no_error() -> void:
	await assert_error(func() -> void: await _start(FIGHTER_FIRST)).is_success()


func test_menu_rows_show_an_icon_a_name_a_key_and_a_cost() -> void:
	await _start(FIGHTER_FIRST)
	var dash := _action_button(StandardAction.DASH)
	assert_object(dash.icon).is_same(Icons.of(StandardAction.DASH))
	assert_str(dash.text).is_equal(Texts.action_name(StandardAction.DASH))
	assert_str(_badge(dash)).is_equal("1")
	assert_str(_cost_box(dash).letter).is_equal(Texts.COST_LETTERS[Action.Cost.ACTION])
	assert_bool(_cost_box(dash).spent).is_false()
	# La ligne Attaquer montre l'arme choisie ; sa page, chaque arme.
	var weapon: WeaponDef = _scene.session.weapon
	assert_object(_command_menu().attack_button.icon).is_same(Art.texture(weapon.icon))
	assert_str(_badge(_command_menu().attack_button)).is_equal(HudTexts.weapon_button(_fighter(), weapon).to_upper())
	var buttons: Dictionary = _scene.session.weapon_buttons
	for each: WeaponDef in buttons:
		assert_object((buttons[each] as Button).icon).is_same(Art.texture(each.icon))
	assert_object(_action_button(ReadyAction.ID).icon).is_same(Icons.of(ReadyAction.ID))
	# L'action dépensée (3 : Esquiver), la case des autres actions est
	# tramée ; pas celle de l'action bonus.
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	assert_bool(_cost_box(_action_button(HideAction.ID)).spent).is_true()
	assert_bool(_cost_box(_action_button(SecondWindAction.ID)).spent).is_false()


func test_categories_open_in_place_of_the_menu() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	# Le Guerrier a Second souffle, dans Capacités ; Foncer est dans Actions.
	assert_bool(menu.features_button.visible).is_true()
	assert_bool(menu.is_in_page(_action_button(SecondWindAction.ID))).is_true()
	assert_bool(_action_button(StandardAction.DASH).is_visible_in_tree()).is_false()
	menu.actions_button.pressed.emit()
	assert_bool(menu.is_page_open()).is_true()
	assert_bool(menu.actions_button.is_visible_in_tree()).is_false()
	assert_bool(_action_button(StandardAction.DASH).is_visible_in_tree()).is_true()
	# Retour : Échap, ou la ligne de retour en tête de la page.
	menu.show_main()
	assert_bool(menu.is_page_open()).is_false()
	assert_bool(menu.actions_button.is_visible_in_tree()).is_true()


func test_a_category_without_rows_leaves_the_menu() -> void:
	await _start_party([&"fighter_lvl1", &"rogue_lvl1"])
	var menu := _command_menu()
	_scene.take_command(_state().party()[0])
	_hud().refresh()
	assert_bool(menu.features_button.visible).is_true()
	_scene.take_command(_state().party()[1])
	_hud().refresh()
	# Le Roublard n'a pas de capacité à jouer.
	assert_bool(menu.features_button.visible).is_false()
	assert_bool(menu.actions_button.visible).is_true()


func test_a_hidden_situational_action_ignores_its_key() -> void:
	await _start(FIGHTER_FIRST)
	# 8 : Se relever, masqué quand on est debout.
	_runner.simulate_key_pressed(KEY_8)
	await _settle()
	assert_int(_state().movement_left).is_equal(6)
	assert_bool(_state().action_used).is_false()


func test_action_keys_are_the_same_for_every_character() -> void:
	await _start_party([&"fighter_lvl1", &"rogue_lvl1"])
	var keys: PackedStringArray = []
	for member in _state().party():
		_scene.take_command(member)
		keys.append(
			(
				"%s %s %s"
				% [
					_badge(_action_button(HideAction.ID)),
					_badge(_action_button(StandUpAction.ID)),
					_badge(_action_button(ReadyAction.ID))
				]
			)
		)
	assert_array(Array(keys)).is_equal(["4 8 9", "4 8 9"])
	# Le Roublard n'a pas Second souffle : ni bouton, ni touche 7.
	assert_bool(_scene.session.action_buttons.has(SecondWindAction.ID)).is_false()


func test_the_attack_page_changes_the_weapon() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	menu.attack_button.pressed.emit()
	assert_bool(menu.is_page_open()).is_true()
	var javelin: WeaponDef = null
	for weapon in _fighter().definition.weapons:
		if weapon.id == &"javelin":
			javelin = weapon
	var buttons: Dictionary = _scene.session.weapon_buttons
	(buttons[javelin] as Button).pressed.emit()
	assert_bool(menu.is_page_open()).is_false()
	assert_object(_scene.session.weapon).is_same(javelin)
	assert_str(_badge(menu.attack_button)).is_equal(HudTexts.weapon_button(_fighter(), javelin).to_upper())


func test_weapon_keys_work_with_the_page_closed() -> void:
	await _start(FIGHTER_FIRST)
	var weapons := _fighter().definition.weapons
	# Q W E par position : la troisième arme.
	_runner.simulate_key_pressed(KEY_E)
	await _runner.simulate_frames(1)
	assert_object(_scene.session.weapon).is_same(weapons[2])
	assert_bool(_command_menu().is_page_open()).is_false()


func test_the_actions_page_holds_ready_help_and_interact() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	for id: StringName in [ReadyAction.ID, HelpAction.ID, InteractAction.ID]:
		assert_bool(menu.is_in_page(_action_button(id))).override_failure_message(str(id)).is_true()
	menu.actions_button.pressed.emit()
	assert_bool(_action_button(ReadyAction.ID).is_visible_in_tree()).is_true()
	# Préparer depuis la page : la question de la réponse s'ouvre, à la place
	# du menu.
	_action_button(ReadyAction.ID).pressed.emit()
	await _runner.simulate_frames(2)
	assert_bool(menu.is_page_open()).is_false()
	assert_bool(menu.is_choosing()).is_true()
	assert_bool(menu.attack_button.is_visible_in_tree()).is_false()
	assert_str(_hint()).is_equal(Texts.READY_RESPONSE_PROMPT)
	menu.choice_picked.emit(-1)
	await _settle()
	assert_bool(menu.is_choosing()).is_false()
	assert_bool(menu.attack_button.is_visible_in_tree()).is_true()


func test_ready_is_chosen_in_two_steps_in_the_menu() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	# Étape 1 : la réponse, dans le menu ; le plateau reste dégagé.
	assert_bool(menu.is_choosing()).is_true()
	assert_bool(_reaction_panel().visible).is_false()
	assert_str(_hint()).is_equal(Texts.READY_RESPONSE_PROMPT)
	var responses := menu.choice_buttons()
	# Neuf réponses (les déplacements regroupés), qui gardent leur nom.
	assert_int(responses.size()).is_equal(9)
	assert_str(responses[1].text).is_equal(Texts.READY_MOVE_GROUP)
	assert_str(responses[2].text).is_equal(Texts.READY_RESPONSE_NAMES[StandardAction.DODGE])
	assert_object(responses[0].icon).is_same(Art.texture(_fighter().definition.weapons[0].icon))
	# 1 : attaquer ; étape 2 : le déclencheur.
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	assert_str(_hint()).contains("quand")
	# Échap : retour à la réponse, sans quitter la question ni ouvrir la pause.
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.simulate_frames(2)
	assert_bool(get_tree().paused).is_false()
	assert_str(_hint()).is_equal(Texts.READY_RESPONSE_PROMPT)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_bool(menu.is_choosing()).is_false()
	var plan := Ready.readied_plan(_state(), _fighter())
	assert_object(plan).is_not_null()
	assert_str(plan.response).is_equal(AttackAction.ID)
	assert_str(plan.trigger).is_equal(ReadyAction.ADJACENT)


func test_ready_moves_are_grouped_then_chosen() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	# 2 : « Se déplacer… », puis lequel : 3, Se désengager ; puis le déclencheur.
	_runner.simulate_key_pressed(KEY_2)
	await _runner.simulate_frames(2)
	assert_str(_hint()).is_equal(Texts.READY_MOVE_PROMPT)
	var moves := menu.choice_buttons()
	assert_str(moves[2].text).is_equal(Texts.READY_RESPONSE_NAMES[StandardAction.DISENGAGE])
	_runner.simulate_key_pressed(KEY_3)
	await _runner.simulate_frames(2)
	assert_str(_hint()).contains(Texts.READY_RESPONSE_NAMES[StandardAction.DISENGAGE])
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_str(Ready.readied_plan(_state(), _fighter()).response).is_equal(StandardAction.DISENGAGE)


func test_escape_at_the_first_ready_step_gives_up() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _settle()
	assert_bool(menu.is_choosing()).is_false()
	assert_object(Ready.readied_plan(_state(), _fighter())).is_null()
	assert_bool(_state().action_used).is_false()


func test_knock_out_is_an_attack_option() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	var weapon_name := HudTexts.weapon_button(_fighter(), _scene.session.weapon)
	assert_bool(_fighter().lethal).is_true()
	assert_str(_badge(menu.attack_button)).is_equal(weapon_name.to_upper())
	# Touche X, page fermée ou non : assommer plutôt que tuer. La ligne
	# Attaquer le rappelle.
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_false()
	assert_str(_badge(menu.attack_button)).is_equal(HudTexts.attack_detail(weapon_name, true).to_upper())
	assert_str(_badge(menu.attack_button)).contains(Texts.KNOCK_OUT.to_upper())
	assert_bool(_scene.session.knock_out_button.button_pressed).is_true()
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_true()
	assert_str(_badge(menu.attack_button)).is_equal(weapon_name.to_upper())
	# Plus de case dans la fiche.
	assert_bool("lethal_check" in (_scene.get_node("%CharacterPanel") as Object)).is_false()


func test_escape_closes_a_page_without_pausing() -> void:
	await _start(FIGHTER_FIRST)
	var menu := _command_menu()
	menu.actions_button.pressed.emit()
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.simulate_frames(1)
	assert_bool(menu.is_page_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_a_menu_row_tip_sits_on_the_side_panel() -> void:
	await _start(FIGHTER_FIRST)
	_command_menu().actions_button.pressed.emit()
	await _runner.simulate_frames(1)
	var hide := _action_button(HideAction.ID)
	_action_bar()._on_action_hovered(HideAction.ID, hide)
	await _runner.simulate_frames(2)
	var tip := _action_tip()
	assert_bool(tip.visible).is_true()
	# Dans la colonne de droite, pas sur le plateau (où s'affiche l'aperçu).
	var panel := (_scene.get_node("%SidePanel") as Control).get_global_rect()
	assert_bool(panel.encloses(tip.get_global_rect())).is_true()
	var board := (_scene.get_node("%BoardArea") as Control).get_global_rect()
	assert_bool(board.intersects(tip.get_global_rect())).is_false()
	# Retour au menu principal : la bulle part avec la page.
	_command_menu().show_main()
	assert_bool(tip.visible).is_false()


func test_cursor_shows_what_a_click_would_do() -> void:
	await _start(FIGHTER_FIRST)
	_hover().on_cell_hovered(_fighter().cell + Vector2i(1, 0))
	assert_int(_hover().cursor_shape).is_equal(Input.CURSOR_POINTING_HAND)
	_hover().on_cell_hovered(Vector2i(11, 7))
	assert_int(_hover().cursor_shape).is_equal(Input.CURSOR_FORBIDDEN)
	_hover().on_cell_hovered(CombatState.NO_CELL)
	assert_int(_hover().cursor_shape).is_equal(Input.CURSOR_ARROW)


func test_hint_reminds_the_gestures_on_the_player_turn() -> void:
	await _start(FIGHTER_FIRST)
	_hover().on_cell_hovered(_fighter().cell + Vector2i(1, 0))
	assert_str((_scene.get_node("%HintLabel") as RichTextLabel).get_parsed_text()).is_equal(Texts.TACTICAL_HINT)
	# Après le premier round, la ligne laisse la place à la narration (le
	# rappel est dans le menu Pause, page « Commandes »).
	_state().round = 2
	_hover().on_cell_hovered(_fighter().cell + Vector2i(0, 1))
	assert_str((_scene.get_node("%HintLabel") as RichTextLabel).get_parsed_text()).is_empty()


func test_a_refusal_shows_in_red_then_fades() -> void:
	await _start(FIGHTER_FIRST)
	var hint: RichTextLabel = _scene.get_node("%HintLabel")
	_hud().warning_seconds = 0.1
	# Foncer deux fois : la seconde est refusée (action déjà utilisée).
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	# (sa touche ne fait rien, son bouton étant grisé : on la tente
	# directement, comme un clic refusé).
	_scene.try_action(StandardAction.new(_fighter(), StandardAction.DASH))
	await _runner.simulate_frames(2)
	assert_str(hint.get_parsed_text()).is_equal(Texts.warning(Texts.reason(Action.ACTION_ALREADY_USED)))
	assert_that(hint.get_theme_color(&"default_color")).is_equal(Palette.DANGER)
	# Le survol ne l'efface pas ; le délai, si.
	_hover().on_cell_hovered(_fighter().cell + Vector2i(1, 0))
	assert_str(hint.get_parsed_text()).is_equal(Texts.warning(Texts.reason(Action.ACTION_ALREADY_USED)))
	await get_tree().create_timer(0.2).timeout
	assert_str(hint.get_parsed_text()).is_not_equal(Texts.warning(Texts.reason(Action.ACTION_ALREADY_USED)))
	assert_that(hint.get_theme_color(&"default_color")).is_not_equal(Palette.DANGER)


func test_hovering_during_the_enemy_turn_keeps_its_message() -> void:
	# Le Gobelin commence, avec une pause avant chaque action.
	await _start(GOBLIN_FIRST, 1.0)
	await _runner.simulate_frames(3)
	var hint: RichTextLabel = _scene.get_node("%HintLabel")
	assert_str(hint.get_parsed_text()).is_equal(Texts.ENEMY_TURN)
	_hover().on_cell_hovered(Vector2i(2, 2))
	assert_str(hint.get_parsed_text()).is_equal(Texts.ENEMY_TURN)


func test_hit_shows_floating_damage() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	# Élan puis clignotement (environ 0,45 s), puis le « −9 » apparaît.
	_runner.set_time_factor(9)
	await get_tree().create_timer(0.6).timeout
	var floating := 0
	for child in (_scene.get_node("%Tokens") as Node).get_children():
		if child is FloatingText:
			floating += 1
	assert_int(floating).is_greater(0)


func test_board_is_built_from_tiles() -> void:
	await _start(FIGHTER_FIRST)
	var board: BoardView = _scene.get_node("%Board")
	var floor_layer: TileMapLayer = board.get_node("Floor")
	var obstacles: TileMapLayer = board.get_node("Obstacles")
	var encounter := _state().encounter
	assert_int(floor_layer.get_used_cells().size()).is_equal(encounter.grid_size.x * encounter.grid_size.y)
	# Arbres, murets et broussailles (terrain difficile) sur la couche du décor.
	assert_array(obstacles.get_used_cells()).contains_exactly_in_any_order(
		encounter.blocked_cells + encounter.low_walls + encounter.difficult_cells
	)
	# Le plateau est centré dans la zone que l'interface lui réserve : la
	# zone le contient.
	var area := (_scene.get_node("%BoardArea") as Control).get_global_rect()
	assert_int(board.cell_size).is_equal(BoardView.fitted_cell_size(area.size, encounter.grid_size))
	var drawn := Rect2(board.position, Vector2(encounter.grid_size * board.cell_size))
	assert_bool(area.encloses(drawn)).is_true()
	assert_float(absf(drawn.get_center().x - area.get_center().x)).is_less_equal(1.0)


func test_combat_plays_its_music_and_hit_sounds() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	assert_object(AudioManager.current_music()).is_same(AudioManager.COMBAT_MUSIC)
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_str(AudioManager.last_effect).is_equal(AudioManager.HIT)


func test_demo_mode_plays_the_same_fight_as_the_simulator() -> void:
	const Scenarios := preload("res://tests/helpers/combat_scenarios.gd")
	Autoplay.enabled = true
	Autoplay.seed_value = 1
	_scene = auto_free(CombatScene.instantiate())
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	for _frame: int in 600:
		await _runner.simulate_frames(1, 50)
		if _state().over:
			break
	assert_bool(_state().over).is_true()
	# Même graine : la scène et le simulateur jouent le même combat.
	var sim := Scenarios.play(1)
	assert_int(_state().round).is_equal(sim.state.round)
	assert_int(_fighter().hp).is_equal(sim.state.combatants[0].hp)
	assert_int(_goblin().hp).is_equal(sim.state.combatants[1].hp)
	assert_int(_state().winner).is_equal(sim.state.winner)


func test_player_choices_are_recorded_with_the_seed() -> void:
	_scene = auto_free(CombatScene.instantiate())
	_scene.seed_value = 5
	_scene.record_path = _record_path
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()
	if _state().active() == _fighter() and not _state().over:
		_flows().on_end_turn_pressed()
		await _settle()
	var recorded := CombatRecord.from_json(FileAccess.get_file_as_string(_record_path))
	assert_object(recorded).is_not_null()
	assert_int(recorded.seed_value).is_equal(5)
	assert_str(recorded.encounter_id).is_equal(&"goblin_ambush")
	assert_int(recorded.party.size()).is_equal(1)
	assert_int(recorded.party[0].hp).is_equal(12)
	assert_bool(recorded.entries.has({"type": EndTurnAction.RECORD})).is_true()


## Un rejeu dont la rencontre n'existe pas ne se monte pas : le contrôleur
## le signale (par défaut, le jeu quitte avec le code 1 au lieu de tourner
## sans fin).
func test_a_replay_that_cannot_be_set_up_is_refused() -> void:
	var recorded := RecordedGames.record(4)
	recorded.encounter_id = &"nowhere"
	Autoplay.replay = recorded
	var refused: Array[CombatSetup.Mode] = []
	_scene = auto_free(CombatScene.instantiate())
	_scene.on_invalid_setup = func(setup: CombatSetup) -> void: refused.append(setup.mode)
	_runner = scene_runner(_scene)
	await _runner.simulate_frames(2)
	assert_array(refused).contains_exactly([CombatSetup.Mode.REPLAY])
	assert_object(_scene.session.state).is_null()


func test_replay_mode_reproduces_the_recorded_combat() -> void:
	var recorded := RecordedGames.record(4)
	Autoplay.replay = recorded
	_scene = auto_free(CombatScene.instantiate())
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 100.0
	_runner = scene_runner(_scene)
	for _frame: int in 900:
		await _runner.simulate_frames(1, 50)
		if _state().over:
			break
	assert_bool(_state().over).is_true()
	assert_dict(CombatRecord.outcome_of(_state())).is_equal(recorded.outcome)


func test_the_end_turn_button_pulses_when_nothing_is_left() -> void:
	await _start(FIGHTER_FIRST)
	assert_object(_scene.session.pulse).is_null()
	# Action utilisée, plus de déplacement, personne à attaquer.
	_state().action_used = true
	Movement.stop_movement(_state())
	_hud().refresh()
	assert_object(_scene.session.pulse).is_not_null()
	assert_str(_hint()).is_equal(Texts.NOTHING_LEFT)


func test_the_end_turn_button_does_not_pulse_while_an_enemy_can_be_attacked() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	Movement.stop_movement(_state())
	_hud().refresh()
	assert_array(_board().attackable).contains_exactly([_goblin().cell])
	assert_object(_scene.session.pulse).is_null()


func test_a_chosen_weapon_with_none_left_gives_way_to_the_melee_weapon() -> void:
	await _start(FIGHTER_FIRST)
	var javelin: WeaponDef = _fighter().definition.weapons[2]
	_action_bar()._on_weapon_pressed(javelin)
	assert_object(_scene.session.weapon).is_same(javelin)
	# Plus de javelots : l'arme de corps à corps revient, son bouton aussi.
	_fighter().quantities[javelin.id] = 0
	_hud().refresh()
	var melee := _fighter().melee_weapon()
	assert_object(_scene.session.weapon).is_same(melee)
	assert_bool(_scene.session.weapon_buttons[melee].button_pressed).is_true()
	assert_bool(_scene.session.weapon_buttons[javelin].disabled).is_true()


## Entre les deux colonnes, une salle de 10×10 garde des cases de 64 px.
func test_a_ten_by_ten_room_keeps_64_px_cells() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0)]
	var enemies: Array[Vector2i] = [Vector2i(9, 9)]
	var ids: Array[StringName] = [&"fighter_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = Fixtures.party_encounter(Vector2i(10, 10), starts, enemies)
	_scene.party_ids = ids
	_scene.dice = _fixed_dice([20, 1])
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()
	assert_int((_scene.get_node("%Board") as BoardView).cell_size).is_equal(BoardView.MAX_CELL_SIZE)


func _cost_box(button: Button) -> CostBox:
	return button.get_node("Right/CostBox")


## Ruse : Foncer prend l'action bonus tant qu'elle reste, puis l'action du
## tour.
func test_cunning_action_dashes_with_the_bonus_action_first() -> void:
	await _start_party([&"alaina_lvl2"], [20, 1])
	var dash := _action_button(StandardAction.DASH)
	assert_str(_cost_box(dash).letter).is_equal(Texts.COST_LETTERS[Action.Cost.BONUS_ACTION])
	dash.pressed.emit()
	await _settle()
	assert_bool(_state().bonus_action_used).is_true()
	assert_bool(_state().action_used).is_false()
	assert_str(_cost_box(dash).letter).is_equal(Texts.COST_LETTERS[Action.Cost.ACTION])
	dash.pressed.emit()
	await _settle()
	assert_bool(_state().action_used).is_true()


## Étincelle divine : le bouton arme la visée, le clic sur un allié le
## soigne.
func test_divine_spark_heals_the_clicked_ally() -> void:
	await _start_party([&"thorgrim_lvl2", &"rollo_lvl2"], [20, 10, 1, 5])
	var rollo := _state().combatants[1]
	rollo.hp = 4
	_action_button(DivineSparkAction.ID).pressed.emit()
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.DIVINE_SPARK)
	assert_str(_hint()).is_equal(Texts.DIVINE_SPARK_ARMED_HINT)
	_flows().on_cell_clicked(rollo.cell)
	await _settle()
	assert_int(rollo.hp).is_equal(12)
	assert_bool(_state().action_used).is_true()
	assert_int(_state().combatants[0].uses_left(Feature.CHANNEL_DIVINITY)).is_equal(1)
