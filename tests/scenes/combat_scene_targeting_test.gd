## Scène de combat : les modes de visée (CombatSession.mode), où le clic
## suivant sur le plateau désigne une créature.
extends "res://tests/helpers/combat_scene_suite.gd"


## Le Guerrier en (0, 0), au loin et en vue un gobelin guerrier de base en
## (6, 2) et un sbire en (6, 5) : deux sortes de monstres à étudier.
## Initiative : 20 pour le Guerrier, 1 pour chaque gobelin.
func _start_against_two(extra: Array) -> void:
	var enemies: Array[Vector2i] = [Vector2i(6, 2)]
	var encounter := Fixtures.encounter(Vector2i(12, 8), Vector2i(0, 0), enemies)
	var minion := EnemyPlacement.new()
	minion.character = Fixtures.goblin_minion()
	minion.cell = Vector2i(6, 5)
	encounter.enemies.append(minion)
	var ids: Array[StringName] = [&"fighter_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.encounter_override = encounter
	_scene.party_ids = ids
	_scene.dice = _fixed_dice([20, 1, 1] + extra)
	_scene.enemy_action_delay = 0.0
	_scene.end_turn_key_guard = 0.0
	_scene.end_delay = 0.0
	_runner = scene_runner(_scene)
	await _settle()


func test_study_waits_for_a_click_on_one_of_two_enemies() -> void:
	# Étudier : 15 au d20.
	await _start_against_two([15])
	_flows().on_action_pressed(StudyAction.ID)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.STUDY)
	assert_str(_hint()).is_equal(Texts.STUDY_ARMED_HINT)
	# Survoler une case vide rappelle ce qu'on attend.
	_hover().on_cell_hovered(Vector2i(3, 3))
	assert_str(_hint()).is_equal(Texts.STUDY_ARMED_HINT)
	# Un clic à côté annule, sans rien jouer.
	_flows().on_cell_clicked(Vector2i(3, 3))
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_str(_hint()).is_empty()
	assert_bool(_state().action_used).is_false()
	# Un clic sur un gobelin l'étudie.
	_flows().on_action_pressed(StudyAction.ID)
	await _settle()
	_flows().on_cell_clicked(Vector2i(6, 5))
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_bool(_state().action_used).is_true()


## L'aperçu d'Étudier entoure les ennemis que l'action accepte : pas une
## créature d'un type qu'aucune compétence ne couvre (avant la 1.8.3,
## l'aperçu refaisait la règle et l'oubliait).
func test_the_study_preview_rings_only_what_study_accepts() -> void:
	await _start_against_two([])
	var minion := _state().combatant_at(Vector2i(6, 5))
	minion.definition = minion.definition.duplicate()
	minion.definition.creature_type = &"unknown_kind"
	_action_button(StudyAction.ID).mouse_entered.emit()
	assert_array(_scene.session.board.ring_cells).contains_exactly([Vector2i(6, 2)])


func test_ending_the_turn_leaves_the_targeting_mode() -> void:
	await _start_against_two([])
	_flows().on_action_pressed(StudyAction.ID)
	await _settle()
	_flows().on_end_turn_pressed()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)


## Une autre action quitte la visée : le clic suivant sur une case libre
## déplace (avant la 1.8.3, Étudier restait armé après Foncer et ce clic
## annulait seulement la visée).
func test_another_action_leaves_the_targeting_mode() -> void:
	await _start_against_two([])
	_flows().on_action_pressed(StudyAction.ID)
	await _settle()
	_flows().on_action_pressed(StandardAction.DASH)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_str(_hint()).is_not_equal(Texts.STUDY_ARMED_HINT)
	_flows().on_cell_clicked(Vector2i(2, 2))
	await _settle()
	assert_that(_fighter().cell).is_equal(Vector2i(2, 2))


## Finir son tour en pleine visée de Magie efface les fléchettes visées et
## leurs anneaux (avant la 1.8.3, ils restaient au tour suivant).
func test_ending_the_turn_while_aiming_darts_clears_them() -> void:
	await _start_against_two([])
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	_flows().on_action_pressed(MagicAction.ID)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	_flows().on_cell_clicked(Vector2i(6, 2))
	await _runner.simulate_frames(1)
	assert_int(_scene.session.magic_targets.size()).is_equal(1)
	_scene.enemy_action_delay = 100.0
	_scene.end_turn_key_guard = 0.0
	_flows().on_end_turn_pressed()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_array(_scene.session.magic_targets).is_empty()
	assert_array(_scene.session.board.aim_cells).is_empty()


## Les anneaux des cibles possibles des fléchettes restent quand la souris
## survole la barre (avant la 1.8.3, l'aperçu d'un bouton les effaçait).
func test_hovering_the_bar_keeps_the_dart_targets() -> void:
	await _start_against_two([])
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	_flows().on_action_pressed(MagicAction.ID)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	var targets: Array[Vector2i] = [Vector2i(6, 2), Vector2i(6, 5)]
	assert_array(_scene.session.board.aim_cells).contains_exactly_in_any_order(targets)
	var button := _action_button(StandardAction.DISENGAGE)
	button.mouse_entered.emit()
	button.mouse_exited.emit()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	assert_array(_scene.session.board.aim_cells).contains_exactly_in_any_order(targets)


## Pendant le tour adverse, une action préparée attend sa case. Espace ne
## touche pas à ce choix : le clic suivant désigne toujours la case (avant la
## 1.8.1, Espace effaçait le mode et la question restait ouverte à jamais).
func test_space_during_an_enemy_turn_keeps_the_readied_cell_choice() -> void:
	# Le Gobelin commence, et sa pause avant d'agir tient le tour ouvert.
	await _start(GOBLIN_FIRST, 30.0)
	await _runner.simulate_frames(2)
	assert_object(_state().active()).is_same(_goblin())
	var prompt := _scene.get_node("%DecisionPrompt") as DecisionPrompt
	var cell := _fighter().cell + Vector2i(0, 1)
	# Note Godot : une coroutine appelée sans await s'exécute jusqu'à sa
	# première attente, puis la main revient ici.
	prompt._pick_ready_cell(_fighter())
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	_runner.simulate_key_pressed(KEY_SPACE)
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.READY_CELL)
	assert_object(_state().active()).is_same(_goblin())
	_flows().on_cell_clicked(cell)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_dict(_scene.session.board.reachable).is_empty()


func test_magic_missile_aims_one_dart_per_click_then_casts() -> void:
	# Trois fléchettes de 1d4 + 1 : 2 + 1 chacune, 9 dégâts au premier gobelin.
	await _start_against_two([2, 2, 2])
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	# Le Guerrier lâche son espadon : la baguette prendra une main libre.
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	_flows().on_action_pressed(MagicAction.ID)
	await _runner.simulate_frames(2)
	assert_bool(_command_menu().is_choosing()).is_true()
	# 1 : une charge, trois fléchettes.
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	var goblin := _state().combatant_at(Vector2i(6, 2))
	for dart in 2:
		_flows().on_cell_clicked(goblin.cell)
		await _runner.simulate_frames(1)
		assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_int(_scene.session.magic_charges).is_equal(0)
	assert_bool(_state().action_used).is_true()
	assert_int(goblin.hp).is_equal(1)


func test_a_click_without_a_target_stops_aiming_the_darts() -> void:
	await _start_against_two([])
	var wand := GameState.registry.item(&"wand_of_magic_missiles")
	_fighter().held.clear()
	Inventory.keep_found(_fighter(), wand, 1)
	_fighter().quantities[wand.id] = 7
	_flows().on_action_pressed(MagicAction.ID)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(2)
	_flows().on_cell_clicked(Vector2i(3, 3))
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_bool(_state().action_used).is_false()
