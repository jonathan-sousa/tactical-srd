## Scène de combat : barre de commandes et actions du joueur.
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


func test_bar_buttons_show_an_icon_above_their_name() -> void:
	await _start(FIGHTER_FIRST)
	var dash := _action_button(StandardAction.DASH)
	assert_object(dash.icon).is_same(Icons.of(StandardAction.DASH))
	assert_str(dash.text).is_equal(Texts.action_name(StandardAction.DASH))
	assert_int(dash.vertical_icon_alignment).is_equal(VERTICAL_ALIGNMENT_TOP)
	assert_bool(_command_bar().is_compact()).is_false()
	# Le bouton Attaque montre l'arme choisie ; le volet, chaque arme.
	var weapon: WeaponDef = _scene.session.weapon
	assert_object(_command_bar().attack_button.icon).is_same(weapon.icon)
	var buttons: Dictionary = _scene.session.weapon_buttons
	for each: WeaponDef in buttons:
		assert_object((buttons[each] as Button).icon).is_same(each.icon)
	assert_object(_action_button(ReadyAction.ID).icon).is_same(Icons.of(ReadyAction.ID))


func test_a_crowded_bar_shrinks_its_names_then_shows_icons_only() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	var disengage := _action_button(StandardAction.DISENGAGE)
	# À terre près d'une arme : Se relever et Ramasser s'ajoutent aux actions
	# du Guerrier. Les noms rapetissent, à la taille native de la police.
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _fighter(), _fighter(), Effect.Expiry.UNTIL_REMOVED))
	_state().ground.append(GroundItem.new(_fighter().definition.weapons[0], _fighter().cell + Vector2i(1, 0)))
	_hud().refresh()
	await _runner.simulate_frames(1)
	assert_bool(bar.is_compact()).is_false()
	assert_str(disengage.text).is_equal(Texts.action_name(StandardAction.DISENGAGE))
	assert_int(disengage.get_theme_font_size(&"font_size")).is_equal(CommandBar.LABEL_FONT_SIZES[-1])
	# Même petits, les noms ne tiennent plus dans une barre réduite à sa
	# largeur minimale (des boutons de MIN_SLOT_WIDTH) : icônes seules.
	var width := bar.size.x
	for button: Button in bar._labels:
		button.custom_minimum_size.x = CommandBar.MIN_SLOT_WIDTH
	bar.size.x = 0.0
	bar.fit()
	assert_bool(bar.is_compact()).is_true()
	assert_str(disengage.text).is_empty()
	assert_object(disengage.icon).is_not_null()
	# Le nom reste dans la bulle.
	_action_bar()._on_action_hovered(StandardAction.DISENGAGE, disengage)
	assert_str(_action_tip().text()).contains(Texts.action_name(StandardAction.DISENGAGE))
	# Debout, l'arme ramassée ailleurs, la barre à sa largeur : les noms
	# reviennent.
	bar.size.x = width
	Effects.remove_effect(_state(), _fighter(), Effect.PRONE)
	_state().ground.clear()
	_hud().refresh()
	await _runner.simulate_frames(1)
	assert_bool(bar.is_compact()).is_false()
	assert_str(disengage.text).is_equal(Texts.action_name(StandardAction.DISENGAGE))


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


func test_the_attack_flyout_changes_the_weapon() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	bar.attack_button.pressed.emit()
	assert_bool(bar.is_flyout_open()).is_true()
	var javelin: WeaponDef = null
	for weapon in _fighter().definition.weapons:
		if weapon.id == &"javelin":
			javelin = weapon
	var buttons: Dictionary = _scene.session.weapon_buttons
	(buttons[javelin] as Button).pressed.emit()
	assert_bool(bar.is_flyout_open()).is_false()
	assert_object(_scene.session.weapon).is_same(javelin)
	assert_str(bar.attack_button.text).contains(HudTexts.weapon_button(_fighter(), javelin))


func test_weapon_keys_work_with_the_flyout_closed() -> void:
	await _start(FIGHTER_FIRST)
	var weapons := _fighter().definition.weapons
	# Q W E par position : la troisième arme.
	_runner.simulate_key_pressed(KEY_E)
	await _runner.simulate_frames(1)
	assert_object(_scene.session.weapon).is_same(weapons[2])
	assert_bool(_command_bar().is_flyout_open()).is_false()


func test_the_more_flyout_holds_ready_help_and_interact() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	for id: StringName in [ReadyAction.ID, HelpAction.ID, InteractAction.ID]:
		assert_bool(bar.is_in_flyout(_action_button(id))).override_failure_message(str(id)).is_true()
	bar.more_button.pressed.emit()
	assert_bool(bar.is_flyout_open()).is_true()
	assert_bool(_action_button(ReadyAction.ID).is_visible_in_tree()).is_true()
	# Préparer depuis le volet : la question de la réponse s'ouvre, dans la
	# barre.
	_action_button(ReadyAction.ID).pressed.emit()
	await _runner.simulate_frames(2)
	assert_bool(bar.is_flyout_open()).is_false()
	assert_bool(bar.is_choosing()).is_true()
	assert_str(_hint()).is_equal(Texts.READY_RESPONSE_PROMPT)
	bar.choice_picked.emit(-1)
	await _settle()
	assert_bool(bar.is_choosing()).is_false()


func test_ready_is_chosen_in_two_steps_in_the_bar() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	# Étape 1 : la réponse, dans la barre ; le plateau reste dégagé.
	assert_bool(bar.is_choosing()).is_true()
	assert_bool(_reaction_panel().visible).is_false()
	assert_str(_hint()).is_equal(Texts.READY_RESPONSE_PROMPT)
	var responses := bar.choice_buttons()
	# Neuf réponses (les déplacements regroupés), qui gardent leur nom.
	assert_int(responses.size()).is_equal(9)
	assert_str(responses[1].text).is_equal(Texts.READY_MOVE_GROUP)
	assert_str(responses[2].text).is_equal(Texts.READY_RESPONSE_NAMES[StandardAction.DODGE])
	assert_object(responses[0].icon).is_same(_fighter().definition.weapons[0].icon)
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
	assert_bool(bar.is_choosing()).is_false()
	var plan := Ready.readied_plan(_state(), _fighter())
	assert_object(plan).is_not_null()
	assert_str(plan.response).is_equal(AttackAction.ID)
	assert_str(plan.trigger).is_equal(ReadyAction.ADJACENT)


func test_ready_moves_are_grouped_then_chosen() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	# 2 : « Se déplacer… », puis lequel : 3, Se désengager ; puis le déclencheur.
	_runner.simulate_key_pressed(KEY_2)
	await _runner.simulate_frames(2)
	assert_str(_hint()).is_equal(Texts.READY_MOVE_PROMPT)
	var moves := bar.choice_buttons()
	assert_str(moves[2].text).is_equal(Texts.READY_RESPONSE_NAMES[StandardAction.DISENGAGE])
	_runner.simulate_key_pressed(KEY_3)
	await _runner.simulate_frames(2)
	assert_str(_hint()).contains(Texts.READY_RESPONSE_NAMES[StandardAction.DISENGAGE])
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_str(Ready.readied_plan(_state(), _fighter()).response).is_equal(StandardAction.DISENGAGE)


func test_escape_at_the_first_ready_step_gives_up() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _settle()
	assert_bool(bar.is_choosing()).is_false()
	assert_object(Ready.readied_plan(_state(), _fighter())).is_null()
	assert_bool(_state().action_used).is_false()


func test_knock_out_is_an_attack_option() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	assert_bool(_fighter().lethal).is_true()
	assert_bool(bar.attack_note_label.visible).is_false()
	# Touche X, volet fermé ou non : assommer plutôt que tuer.
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_false()
	assert_bool(bar.attack_note_label.visible).is_true()
	assert_str(bar.attack_note_label.text).is_equal(Texts.KNOCK_OUT)
	assert_bool(_scene.session.knock_out_button.button_pressed).is_true()
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_true()
	assert_bool(bar.attack_note_label.visible).is_false()
	# Plus de case dans la fiche.
	assert_bool("lethal_check" in (_scene.get_node("%CharacterPanel") as Object)).is_false()


func test_escape_closes_a_flyout_without_pausing() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	bar.more_button.pressed.emit()
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.simulate_frames(1)
	assert_bool(bar.is_flyout_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_a_bar_button_tip_sits_on_the_side_panel() -> void:
	await _start(FIGHTER_FIRST)
	var hide := _action_button(HideAction.ID)
	_action_bar()._on_action_hovered(HideAction.ID, hide)
	await _runner.simulate_frames(2)
	var tip := _action_tip()
	assert_bool(tip.visible).is_true()
	# Sur le panneau droit, pas sur le plateau (où s'affiche l'aperçu).
	var panel := (_scene.get_node("%SidePanel") as Control).get_global_rect()
	assert_bool(panel.encloses(tip.get_global_rect())).is_true()
	var board := (_scene.get_node("%BoardArea") as Control).get_global_rect()
	assert_bool(board.intersects(tip.get_global_rect())).is_false()
	# Le volet « Plus… » ouvert déborde sur le panneau : la bulle passe
	# au-dessus.
	_command_bar().more_button.pressed.emit()
	await _runner.simulate_frames(2)
	var ready := _action_button(ReadyAction.ID)
	_action_bar()._on_action_hovered(ReadyAction.ID, ready)
	await _runner.simulate_frames(2)
	assert_float(tip.get_global_rect().end.y).is_less_equal(_command_bar().open_flyout_rect().position.y)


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
	assert_str((_scene.get_node("%HintLabel") as Label).text).is_equal(Texts.TACTICAL_HINT)
	# Après le premier round, la ligne laisse la place à la narration (le
	# rappel est dans le menu Pause, page « Commandes »).
	_state().round = 2
	_hover().on_cell_hovered(_fighter().cell + Vector2i(0, 1))
	assert_str((_scene.get_node("%HintLabel") as Label).text).is_empty()


func test_a_refusal_shows_in_red_then_fades() -> void:
	await _start(FIGHTER_FIRST)
	var hint: Label = _scene.get_node("%HintLabel")
	_hud().warning_seconds = 0.1
	# Foncer deux fois : la seconde est refusée (action déjà utilisée).
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	# (sa touche ne fait rien, son bouton étant grisé : on la tente
	# directement, comme un clic refusé).
	_scene.try_action(StandardAction.new(_fighter(), StandardAction.DASH))
	await _runner.simulate_frames(2)
	assert_str(hint.text).is_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	assert_that(hint.get_theme_color(&"font_color")).is_equal(Palette.DANGER)
	# Le survol ne l'efface pas ; le délai, si.
	_hover().on_cell_hovered(_fighter().cell + Vector2i(1, 0))
	assert_str(hint.text).is_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	await get_tree().create_timer(0.2).timeout
	assert_str(hint.text).is_not_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	assert_that(hint.get_theme_color(&"font_color")).is_not_equal(Palette.DANGER)


func test_hovering_during_the_enemy_turn_keeps_its_message() -> void:
	# Le Gobelin commence, avec une pause avant chaque action.
	await _start(GOBLIN_FIRST, 1.0)
	await _runner.simulate_frames(3)
	var hint: Label = _scene.get_node("%HintLabel")
	assert_str(hint.text).is_equal(Texts.ENEMY_TURN)
	_hover().on_cell_hovered(Vector2i(2, 2))
	assert_str(hint.text).is_equal(Texts.ENEMY_TURN)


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
	# Le plateau est centré dans la zone que l'interface lui réserve, en
	# cases de 64 px : la zone les contient.
	var area := (_scene.get_node("%BoardArea") as Control).get_global_rect()
	assert_int(board.cell_size).is_equal(BoardView.MAX_CELL_SIZE)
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
