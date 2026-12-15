## Scène de combat : déroulé des tours, réactions, tour adverse, fin du combat, rejeu.
extends "res://tests/helpers/combat_scene_suite.gd"


func test_combat_scene_starts() -> void:
	await _start(FIGHTER_FIRST)
	assert_int(_state().round).is_equal(1)
	assert_object(_state().active()).is_same(_fighter())
	assert_int(_state().combatants.size()).is_equal(2)


## La scène est bien montée : chaque composant connaît les frères qu'il
## appelle (références réglées dans combat.tscn), et la session a son état
## et toutes ses vues communes.
func test_the_scene_wires_every_component_and_shared_view() -> void:
	await _start(FIGHTER_FIRST)
	var references: Dictionary[String, Array] = {
		"HoverPreview.hud": [_hover().hud, _hud()],
		"ActionBar.hud": [_action_bar().hud, _hud()],
		"ActionBar.action_flows": [_action_bar().action_flows, _flows()],
		"ActionFlows.controller": [_flows().controller, _scene],
		"ActionFlows.hud": [_flows().hud, _hud()],
		"ActionFlows.decision_prompt": [_flows().decision_prompt, _decision_prompt()],
		"ActionFlows.hover_preview": [_flows().hover_preview, _hover()],
		"ActionFlows.action_bar": [_flows().action_bar, _action_bar()],
		"DecisionPrompt.controller": [_decision_prompt().controller, _scene],
		"DecisionPrompt.hud": [_decision_prompt().hud, _hud()],
		"CombatHud.action_bar": [_hud().action_bar, _action_bar()],
		"CombatHud.hover_preview": [_hud().hover_preview, _hover()],
	}
	for name: String in references:
		var pair: Array = references[name]
		assert_object(pair[0]).override_failure_message("Référence manquante : %s" % name).is_not_null()
		assert_object(pair[0]).override_failure_message("Mauvaise référence : %s" % name).is_same(pair[1])
	var session := _scene.session
	assert_object(_hud().session).is_same(session)
	assert_object(_flows().session).is_same(session)
	assert_object(_action_bar().session).is_same(session)
	assert_object(_hover().session).is_same(session)
	assert_object(_decision_prompt().session).is_same(session)
	var views: Dictionary[String, Object] = {
		"state": session.state,
		"player": session.player,
		"board": session.board,
		"board_area": session.board_area,
		"command_menu": session.command_menu,
		"hint_label": session.hint_label,
		"panel": session.panel,
		"initiative_bar": session.initiative_bar,
		"end_turn_button": session.end_turn_button,
		"decision_panel": session.decision_panel,
		"decision_yes_button": session.decision_yes_button,
		"decision_no_button": session.decision_no_button,
		"tooltip": session.tooltip,
		"action_tip": session.action_tip,
		"sheet": session.sheet,
		"knock_out_button": session.knock_out_button,
		"weapon": session.weapon,
	}
	for name: String in views:
		assert_object(views[name]).override_failure_message("Vue manquante : CombatSession.%s" % name).is_not_null()
	assert_bool(session.action_buttons.is_empty()).is_false()
	assert_bool(session.action_factories.is_empty()).is_false()
	assert_bool(session.weapon_buttons.is_empty()).is_false()
	assert_bool(session.unarmed_buttons.is_empty()).is_false()
	assert_int(session.tokens.size()).is_equal(_state().combatants.size())


func test_player_moves_then_ends_turn_and_goblin_plays() -> void:
	# Des 1 naturels pour le Gobelin : il rate sa cachette et son tir.
	await _start(FIGHTER_FIRST + [1, 1])
	var reachable := Movement.reachable_cells(_state())
	var destination := _fighter().cell + Vector2i(1, 0)
	assert_bool(reachable.has(destination)).is_true()

	_flows().on_cell_clicked(destination)
	await _settle()
	assert_that(_fighter().cell).is_equal(destination)
	assert_int(_state().movement_left).is_equal(Movement.speed_in_squares(_state(), _fighter()) - 1)

	var goblin_start := _goblin().cell
	_flows().on_end_turn_pressed()
	await _settle()
	# Le Gobelin a joué son tour, puis la main revient au Guerrier au round 2.
	assert_that(_goblin().cell).is_not_equal(goblin_start)
	assert_object(_state().active()).is_same(_fighter())
	assert_int(_state().round).is_equal(2)


func test_refused_click_explains_why() -> void:
	await _start(FIGHTER_FIRST)
	var far := Vector2i(11, 7)
	_flows().on_cell_clicked(far)
	await _runner.simulate_frames(1)
	var hint: RichTextLabel = _scene.get_node("%HintLabel")
	assert_str(hint.get_parsed_text()).is_equal(
		Texts.warning(Texts.reason(MoveAction.new(_fighter(), far).validate(_state())))
	)
	assert_str(hint.get_parsed_text()).is_not_empty()


func test_standalone_victory_shows_result_panel() -> void:
	# Coup critique (20 naturel) puis 4d6 à 6, deux fois (Savage Attacker) :
	# 27 dégâts, le Gobelin tombe.
	await _start(FIGHTER_FIRST + [20, 6, 6, 6, 6, 6, 6, 6, 6])
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_bool(_state().over).is_true()
	assert_int(_state().winner).is_equal(Combatant.Side.PLAYER)
	assert_bool((_scene.get_node("%ResultPanel") as Control).visible).is_true()
	assert_str((_scene.get_node("%ResultLabel") as Label).text).is_equal(Texts.VICTORY)


## Le journal est un tiroir fermé ; son bouton, ou J, l'ouvre et le ferme.
func test_the_log_drawer_opens_with_its_button_or_j() -> void:
	await _start(FIGHTER_FIRST)
	var drawer: Control = _scene.get_node("%LogDrawer")
	var button: Button = _scene.get_node("%LogButton")
	assert_bool(drawer.visible).is_false()
	assert_str(button.text).is_equal(Texts.LOG_BUTTON)
	button.button_pressed = true
	assert_bool(drawer.visible).is_true()
	_runner.simulate_key_pressed(KEY_J)
	await _runner.simulate_frames(2)
	assert_bool(drawer.visible).is_false()
	_runner.simulate_key_pressed(KEY_J)
	await _runner.simulate_frames(2)
	assert_bool(drawer.visible).is_true()


## Sous le plateau, la dernière ligne du journal, sauf quand une aide
## s'affiche : elle prend sa place, puis la rend.
func test_the_narration_line_tells_the_last_event_unless_a_hint_shows() -> void:
	await _start(FIGHTER_FIRST + [15, 4, 4, 1, 1])
	_put_goblin_next_to_fighter()
	_goblin().hp = 30
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	var narration: RichTextLabel = _scene.get_node("%NarrationLabel")
	var journal := (_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()
	assert_str(narration.get_parsed_text()).is_not_empty()
	assert_str(journal).contains(narration.get_parsed_text())
	assert_str(narration.get_parsed_text()).contains(_fighter().display_name)
	_hud().set_hint(Texts.NOTHING_LEFT)
	assert_bool(narration.visible).is_false()
	_hud().set_hint("")
	assert_bool(narration.visible).is_true()


func test_the_log_announces_the_round_the_turn_and_the_end() -> void:
	# Même coup critique que ci-dessus : le Gobelin tombe.
	await _start(FIGHTER_FIRST + [20, 6, 6, 6, 6, 6, 6, 6, 6])
	var journal := _scene.get_node("%CombatLog") as RichTextLabel
	assert_str(journal.get_parsed_text()).contains(LogTexts.round_header(1))
	assert_str(journal.get_parsed_text()).contains(LogTexts.turn_line(TurnStartedEvent.new(_fighter(), 1)))
	# Le pion de celui qui joue est mis en avant.
	assert_bool((_scene.session.tokens[_fighter()] as TokenView).active).is_true()
	assert_bool((_scene.session.tokens[_goblin()] as TokenView).active).is_false()
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_str(journal.get_parsed_text()).contains(LogTexts.end_line(Combatant.Side.PLAYER))


func test_a_studied_monster_is_not_kept_outside_the_story() -> void:
	var known: Array[StringName] = GameState.known_monsters.duplicate()
	await _start(FIGHTER_FIRST)
	_events().monster_studied.emit(&"goblin_warrior")
	assert_array(GameState.known_monsters).is_equal(known)


func test_a_studied_monster_stays_known_for_the_whole_story() -> void:
	var known: Array[StringName] = GameState.known_monsters.duplicate()
	var party: Array[PartyMember] = []
	GameState.current_step_id = &"goblin_ambush"
	for definition in GameState.party_definitions():
		party.append(PartyMember.fresh(definition))
	GameState.party = party
	GameState.known_monsters.clear()
	_scene = auto_free(CombatScene.instantiate())
	_scene.dice = _fixed_dice([20, 2, 1])
	_scene.end_delay = 0.0
	_scene.on_story_end = func(_outcome: int, _survivors: Array[Combatant]) -> void: pass
	_runner = scene_runner(_scene)
	await _settle()
	_events().monster_studied.emit(&"goblin_warrior")
	var learned: Array[StringName] = GameState.known_monsters.duplicate()
	GameState.known_monsters = known
	assert_array(learned).contains_exactly([&"goblin_warrior"])


func test_story_victory_reports_remaining_hp_without_result_panel() -> void:
	GameState.current_step_id = &"goblin_ambush"
	var definitions := GameState.party_definitions()
	var fighter := PartyMember.fresh(definitions[0])
	fighter.hp = 7
	fighter.resources[Feature.SECOND_WIND] = 1
	fighter.resources[Feature.HEROIC_INSPIRATION] = 0
	var party: Array[PartyMember] = [fighter, PartyMember.fresh(definitions[1])]
	GameState.party = party
	var reported: Array = []
	_scene = auto_free(CombatScene.instantiate())
	# Embuscade : le gobelin, en vue du Roublard, ne peut pas se cacher.
	# Initiative : Guerrier 20, Roublard 2, gobelin 1. Puis un 20 naturel du
	# Guerrier et des dégâts (4d6+3 deux fois, Savage Attacker).
	_scene.dice = _fixed_dice([20, 2, 1, 20, 6, 6, 6, 6, 6, 6, 6, 6])
	_scene.end_delay = 0.0
	_scene.on_story_end = func(outcome: int, survivors: Array[Combatant]) -> void:
		reported.append([outcome, survivors[0].hp, survivors.size()])
	_runner = scene_runner(_scene)
	await _settle()
	# Le groupe de l'histoire : Guerrier et Roublard. Alert : on refuse.
	assert_int(_state().party().size()).is_equal(2)
	assert_bool(_reaction_panel().visible).is_true()
	(_scene.get_node("%DecisionNoButton") as Button).pressed.emit()
	await _settle()
	# Les PV et ressources restants de l'histoire sont repris.
	assert_int(_fighter().hp).is_equal(7)
	assert_int(_fighter().uses_left(Feature.SECOND_WIND)).is_equal(1)
	assert_bool(_fighter().uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()

	var goblin := _state().combatants[2]
	var cell := _fighter().cell + Vector2i(1, 0)
	if _state().combatant_at(cell) != null:
		cell = _fighter().cell + Vector2i(0, -1)
	goblin.cell = cell
	var token: TokenView = _scene.session.tokens[goblin]
	token.cell = cell
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	await _runner.simulate_frames(2)
	assert_array(reported).is_equal([[GameState.Outcome.VICTORY, 7, 2]])
	assert_bool((_scene.get_node("%ResultPanel") as Control).visible).is_false()


func test_pause_freezes_the_enemy_turn() -> void:
	await _start(GOBLIN_FIRST + [1, 1], 0.5)
	await _runner.simulate_frames(2)
	var goblin_start := _goblin().cell
	assert_object(_state().active()).is_same(_goblin())

	get_tree().paused = true
	# 4 s de jeu en pause, en accéléré (la suite du tour aussi).
	_runner.set_time_factor(9)
	await get_tree().create_timer(4.0).timeout
	assert_that(_goblin().cell).is_equal(goblin_start)
	assert_object(_state().active()).is_same(_goblin())

	get_tree().paused = false
	await _settle()
	assert_that(_goblin().cell).is_not_equal(goblin_start)
	assert_object(_state().active()).is_same(_fighter())


func test_every_engine_event_has_a_display() -> void:
	await _start(FIGHTER_FIRST)
	var handlers: Dictionary = _events().handlers
	var checked := 0
	# Note Godot : la liste des classes globales (`class_name`) donne pour
	# chacune son script et sa classe parente.
	for info: Dictionary in ProjectSettings.get_global_class_list():
		if info["base"] != &"CombatEvent":
			continue
		checked += 1
		(
			assert_bool(handlers.has(load(info["path"])))
			. override_failure_message("Événement sans affichage : %s" % info["class"])
			. is_true()
		)
	assert_int(checked).is_greater(0)


func test_action_bar_key_makes_the_fighter_dodge() -> void:
	await _start(FIGHTER_FIRST)
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	assert_bool(Effects.has_effect(_state(), _fighter(), Effect.DODGING)).is_true()
	assert_bool(_state().action_used).is_true()
	# Les actions sont grisées ; Second souffle (action bonus) reste possible.
	var buttons: Dictionary = _scene.session.action_buttons
	for kind: StringName in StandardAction.ALL:
		assert_bool((buttons[kind] as Button).disabled).is_true()
	assert_bool((buttons[SecondWindAction.ID] as Button).disabled).is_false()


func test_goblin_reacts_when_the_fighter_walks_away() -> void:
	# 1 naturel : l'attaque d'opportunité du Gobelin rate.
	await _start(FIGHTER_FIRST + [1])
	_put_goblin_next_to_fighter()
	var away := _fighter().cell + Vector2i(-1, 0)
	_flows().on_cell_clicked(away)
	await _settle()
	assert_that(_fighter().cell).is_equal(away)
	assert_bool(_goblin().reaction_available).is_false()
	assert_bool(_reaction_panel().visible).is_false()


func test_player_is_asked_and_accepts_the_opportunity_attack() -> void:
	Settings.automatic_choices = false
	# 15 + 5 = 20 contre CA 15, touché ; 2d6+3 avec 1 et 1, relevés à 3 par
	# Great Weapon Fighting, deux fois (Savage Attacker) : 9 dégâts.
	await _goblin_walks_away_from_fighter([15, 1, 1, 1, 1])
	assert_bool(_reaction_panel().visible).is_true()
	var question: RichTextLabel = _scene.get_node("%DecisionQuestionLabel")
	# L'épée en main, la frappe à mains nues, Agripper, Pousser : au choix.
	assert_str(question.get_parsed_text()).contains(PromptTexts.reaction_weapon_prompt(_goblin()))

	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(40, 50)
	# Savage Attacker : les deux jets valent 9, il garde le premier.
	assert_object(_state().pending).is_instanceof(SavageAttackerWindow)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(40, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_fighter().reaction_available).is_false()
	assert_object(_state().pending).is_null()


func test_player_can_decline_the_opportunity_attack() -> void:
	Settings.automatic_choices = false
	await _goblin_walks_away_from_fighter([])
	_runner.simulate_key_pressed(KEY_N)
	await _runner.simulate_frames(40, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_goblin().hp).is_equal(10)
	assert_bool(_fighter().reaction_available).is_true()
	assert_object(_state().pending).is_null()


## Espace finit le tour et fait avancer le Pas à pas : sur une question, il
## ne répond rien (avant la 1.8.3, le premier bouton avait le focus et
## Espace le validait). On répond par un clic, 1, 2… ou O / N.
func test_space_does_not_answer_a_question() -> void:
	Settings.automatic_choices = false
	await _goblin_walks_away_from_fighter([])
	_runner.simulate_key_pressed(KEY_SPACE)
	await _runner.simulate_frames(10, 50)
	assert_bool(_reaction_panel().visible).is_true()
	assert_bool(_fighter().reaction_available).is_true()
	assert_object(_state().pending).is_not_null()
	for button: Button in _reaction_panel().find_children("*", "Button", true, false):
		assert_int(button.focus_mode).override_failure_message(button.text).is_equal(Control.FOCUS_NONE)


## « Décider pour moi » : le Guerrier frappe le gobelin qui s'éloigne, et
## garde le meilleur jet de Savage Attacker, sans rien demander.
func test_automatic_choices_strike_without_asking() -> void:
	Settings.automatic_choices = true
	await _goblin_walks_away_from_fighter([15, 1, 1, 1, 1])
	await _runner.simulate_frames(40, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_fighter().reaction_available).is_false()
	assert_object(_state().pending).is_null()


func test_savage_attacker_asks_which_roll_to_keep() -> void:
	Settings.automatic_choices = false
	# 15 + 5 = 20 : touché. Jets : 4 + 4 + 3 = 11, puis 6 + 6 + 3 = 15.
	await _start(FIGHTER_FIRST + [15, 4, 4, 6, 6])
	_put_goblin_next_to_fighter()
	_goblin().hp = 30
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	assert_object(_state().pending).is_instanceof(SavageAttackerWindow)
	# Il garde le premier jet, le plus faible : c'est son choix.
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_int(_goblin().hp).is_equal(19)


func test_second_wind_key_heals_the_fighter() -> void:
	# 1d10 + 1 : 5 + 1 = 6 PV.
	await _start(FIGHTER_FIRST + [5])
	_fighter().hp = 4
	_runner.simulate_key_pressed(KEY_7)
	await _settle()
	assert_int(_fighter().hp).is_equal(10)
	assert_bool(_state().bonus_action_used).is_true()
	assert_bool(_state().action_used).is_false()


func test_missed_attack_offers_heroic_inspiration() -> void:
	Settings.automatic_choices = false
	# 2 + 5 = 7 : raté. Relance : 15, touché, 2d6 à 4 et 4 deux fois : 11.
	await _start(FIGHTER_FIRST + [2, 15, 4, 4, 4, 4])
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	var question: RichTextLabel = _scene.get_node("%DecisionQuestionLabel")
	assert_str(question.get_parsed_text()).contains("Relancer")

	_runner.simulate_key_pressed(KEY_O)
	await _settle()
	assert_bool(_fighter().uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()
	# Savage Attacker : deux jets de 11, il garde le premier.
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	assert_bool(_state().over).is_true()


func test_choosing_the_javelin_throws_it_at_range() -> void:
	# 15 + 5 : touché à 25 ft ; 1d6 à 1 et 1 (Savage Attacker) : 4 dégâts.
	await _start(FIGHTER_FIRST + [15, 1, 1])
	_place_goblin(_fighter().cell + Vector2i(5, 1))
	var javelin: WeaponDef = _fighter().definition.weapons[2]
	_action_bar()._on_weapon_pressed(javelin)
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_int(_fighter().quantity(javelin)).is_equal(7)
	assert_int(_goblin().hp).is_equal(6)
	assert_bool(Effects.has_effect(_state(), _goblin(), Effect.SLOWED)).is_true()


func test_ambush_shows_the_hidden_goblin_as_a_ghost_until_found() -> void:
	await _start(AMBUSHED_FIGHTER_FIRST + [20])
	var token: TokenView = _scene.session.tokens[_goblin()]
	assert_bool(Stealth.is_hidden(_state(), _goblin())).is_true()
	assert_bool(token.ghost).is_true()
	# Chercher (touche 5) : 20 + 3 = 23, au-dessus de sa Discrétion (18).
	_runner.simulate_key_pressed(KEY_5)
	await _settle()
	assert_bool(Stealth.is_hidden(_state(), _goblin())).is_false()
	assert_bool(token.ghost).is_false()


func test_clicking_the_ghost_attacks_blindly() -> void:
	# Désavantage : 10 et 10, 15 contre CA 15 : touché. 2d6 + 3 deux fois
	# (Savage Attacker), tout à 6 : 15 dégâts, le Gobelin meurt.
	await _start(AMBUSHED_FIGHTER_FIRST + [10, 10, 6, 6, 6, 6])
	var cell := _fighter().cell + Vector2i(1, 0)
	_place_goblin(cell)
	_flows().on_cell_clicked(cell)
	await _settle()
	assert_bool(_goblin().dead).is_true()
	assert_bool(_state().over).is_true()


func test_unconscious_player_turn_passes_with_a_death_save() -> void:
	# Le Gobelin tire sur le Guerrier inconscient et rate (1), puis le
	# troisième succès (10) stabilise le Guerrier : défaite.
	await _start(FIGHTER_FIRST + [1, 10])
	HitPoints.apply_damage(_state(), _fighter(), 12, DamageType.Type.SLASHING)
	_fighter().death_save_successes = 2
	_scene.after_action()
	await _settle()
	assert_bool(_fighter().stable).is_true()
	assert_bool(_state().over).is_true()
	assert_str((_scene.get_node("%ResultLabel") as Label).text).is_equal(Texts.DEFEAT)


## Quitter la scène pendant une question en suspens libère le combat : le
## contrôleur lâche les questions (CombatState.release) quand il est libéré.
## Sans cela, la fonction de suite de la question, qui pointe vers l'état,
## le retiendrait à jamais (voir memory_test).
func test_leaving_the_scene_on_an_open_question_frees_the_combat() -> void:
	await _start(FIGHTER_FIRST)
	var watched := _open_question_pointing_to_the_state()
	_scene.free()
	assert_object(watched.get_ref()).override_failure_message("Combat non libéré").is_null()


## Une question en suspens dont la suite pointe vers l'état, comme celles du
## moteur. Construite dans sa propre fonction : seule la WeakRef reste.
func _open_question_pointing_to_the_state() -> WeakRef:
	var state := _state()
	var test := D20Test.new(_fighter(), D20Test.Kind.ABILITY_CHECK, CharacterDef.STEALTH, Dice.RollMode.NORMAL, 0, 10)
	test.finish = func(_rolled: D20Test, _dice: Dice) -> Array[CombatEvent]: return state.check_end()
	state.pending = InspirationWindow.for_test(test)
	return weakref(state)
