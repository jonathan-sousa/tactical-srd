## Scène de combat : plateau, bulles au survol, fiche au clic droit, budget du tour.
extends "res://tests/helpers/combat_scene_suite.gd"


func test_hovering_an_enemy_shows_the_tooltip_with_hit_chance() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_hover().on_cell_hovered(_goblin().cell)
	assert_bool(_tooltip().visible).is_true()
	var text := _tooltip().text()
	assert_str(text).contains("Gobelin guerrier")
	# Le cartouche : la CA dans le bouclier, l'état (monstre non étudié).
	assert_str(_tooltip().summary().text()).is_equal("CA 15 · Indemne")
	assert_str(text).contains("au contact")
	# Épée + 5 contre CA 15 : 55 %, 2d6 + 3 avec Great Weapon Fighting.
	assert_str(text).contains("55 % pour toucher · 9 à 15 dégâts")


func test_enemy_hit_points_are_approximate_until_the_monster_is_studied() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_goblin().hp = 7
	var token: TokenView = _scene.session.tokens[_goblin()]
	assert_bool(token.exact_hp).is_false()
	_hover().on_cell_hovered(_goblin().cell)
	assert_str(_tooltip().text()).contains("Blessé")
	assert_str(_tooltip().text()).not_contains("7 / 10")
	# Étudié : ses PV s'affichent en chiffres.
	_state().known_monsters.append(_goblin().definition.id)
	_hud().refresh()
	assert_bool(token.exact_hp).is_true()
	assert_str(_tooltip().text()).contains("PV 7 / 10")


func test_an_unknown_monster_sheet_hides_its_attacks_and_abilities() -> void:
	await _start(FIGHTER_FIRST)
	_hover().on_cell_right_clicked(_goblin().cell)
	var sheet := _sheet().text()
	assert_str(sheet).contains(Texts.SHEET_UNKNOWN).not_contains("au toucher")
	assert_str(sheet).contains("CA 15 · Indemne").contains("Fée de taille petite · ennemi")
	assert_str(sheet).contains("DEX ? sauv. ?")
	_sheet().close()
	_state().known_monsters.append(_goblin().definition.id)
	_hover().on_cell_right_clicked(_goblin().cell)
	sheet = _sheet().text()
	assert_str(sheet).not_contains(Texts.SHEET_UNKNOWN).contains("au toucher")
	# Dextérité 15 : +2, sans maîtrise de sauvegarde (Gobelin guerrier du SRD).
	assert_str(sheet).contains("CA 15 · PV 10 / 10").contains("DEX +2 sauv. +2").contains("SAG -1 sauv. -1")
	assert_array(_sheet().proficient_saves()).is_empty()


## Les sauvegardes maîtrisées sont en négatif : Force et Constitution pour le
## Guerrier.
func test_the_fighter_sheet_shows_his_proficient_saves() -> void:
	await _start(FIGHTER_FIRST)
	_hover().on_cell_right_clicked(_fighter().cell)
	assert_bool(_sheet().visible).is_true()
	assert_array(_sheet().proficient_saves()).contains_exactly(["FOR", "CON"])
	assert_str(_sheet().text()).contains("allié")


func test_the_enemy_bubble_shows_its_effect_pictograms() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED))
	_hover().on_cell_hovered(_goblin().cell)
	assert_int(_tooltip().summary().pictogram_count()).is_equal(1)
	assert_str(_tooltip().text()).contains(Texts.effect_name(Effect.PRONE))


func test_a_hidden_enemy_has_no_summary() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 20))
	_hover().on_cell_hovered(_goblin().cell)
	assert_object(_tooltip().summary()).is_null()


func test_hovering_open_grass_shows_only_the_path_cost() -> void:
	await _start(FIGHTER_FIRST)
	var next := _fighter().cell + Vector2i(1, 0)
	_hover().on_cell_hovered(next)
	assert_bool(_tooltip().visible).is_false()
	assert_int(_board().path_cost).is_equal(1)
	assert_array(_board().path_preview).contains_exactly([next])


func test_hovering_a_tree_explains_its_rule() -> void:
	await _start(FIGHTER_FIRST)
	var tree: Vector2i = _state().encounter.blocked_cells[0]
	_hover().on_cell_hovered(tree)
	assert_bool(_tooltip().visible).is_true()
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_NAMES[CellInfo.Terrain.OBSTACLE])
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_RULES[CellInfo.Terrain.OBSTACLE])


func test_hovering_undergrowth_explains_its_rule_and_counts_double() -> void:
	await _start(FIGHTER_FIRST)
	var brush: Vector2i = _state().encounter.difficult_cells[0]
	_hover().on_cell_hovered(brush)
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_RULES[CellInfo.Terrain.DIFFICULT])
	var path := Movement.find_path(_state(), _fighter(), brush)
	assert_int(_board().path_cost).is_equal(Movement.path_cost(_state(), _fighter(), path))
	assert_int(_board().path_cost).is_greater(path.size())


func test_path_out_of_reach_warns_of_an_opportunity_attack() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	var away := _fighter().cell + Vector2i(-1, 0)
	_hover().on_cell_hovered(away)
	assert_str(_tooltip().text()).contains("Attaque d'opportunité de Gobelin guerrier")
	assert_bool(_board().path_warning).is_true()
	assert_bool(_board().threat_preview.has(_fighter().cell)).is_true()


func test_aiming_from_afar_draws_the_line_of_fire() -> void:
	await _start(FIGHTER_FIRST)
	_place_goblin(Vector2i(5, 6))
	var javelin: WeaponDef = null
	for weapon in _fighter().definition.weapons:
		if weapon.id == &"javelin":
			javelin = weapon
	_action_bar()._on_weapon_pressed(javelin)
	_hover().on_cell_hovered(_goblin().cell)
	assert_array(_board().aim).contains_exactly([_fighter().cell, _goblin().cell])
	assert_str(_tooltip().text()).contains("Javelot")


func test_tooltip_hides_when_leaving_the_board() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_hover().on_cell_hovered(_goblin().cell)
	_hover().on_cell_hovered(CombatState.NO_CELL)
	assert_bool(_tooltip().visible).is_false()


func test_right_click_opens_the_enemy_sheet_and_escape_closes_it() -> void:
	await _start(FIGHTER_FIRST)
	_hover().on_cell_right_clicked(_goblin().cell)
	assert_bool(_sheet().visible).is_true()
	var text := _sheet().text()
	assert_str(text).contains("Gobelin guerrier")
	assert_str(text).contains("Cimeterre")
	assert_str(text).contains("Arc court")
	# Pas encore étudié : ses capacités restent inconnues.
	assert_str(text).not_contains(_goblin().definition.feature(Feature.NIMBLE_ESCAPE).display_name).contains(
		Texts.SHEET_UNKNOWN
	)
	# Échap ferme la fiche sans ouvrir le menu pause.
	_runner.simulate_action_pressed("ui_cancel")
	await _runner.simulate_frames(2)
	assert_bool(_sheet().visible).is_false()
	assert_bool(get_tree().paused).is_false()


## Espace (ou toute action) avec la fiche ouverte : elle se ferme, au lieu
## de rester au milieu du plateau, périmée, pendant le tour adverse (avant
## la 1.8.3).
func test_ending_the_turn_closes_the_sheet() -> void:
	await _start(FIGHTER_FIRST, 100.0)
	await _runner.simulate_frames(2)
	_hover().on_cell_right_clicked(_goblin().cell)
	assert_bool(_sheet().visible).is_true()
	_runner.simulate_key_pressed(KEY_SPACE)
	await _runner.simulate_frames(2)
	assert_object(_state().active()).is_same(_goblin())
	assert_bool(_sheet().visible).is_false()


func test_sheet_explains_effects() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED))
	_hover().on_cell_right_clicked(_goblin().cell)
	assert_str(_sheet().text()).contains(EffectTexts.description_of(Effect.PRONE))


func test_no_sheet_for_a_hidden_enemy() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 20))
	_hover().on_cell_right_clicked(_goblin().cell)
	assert_bool(_sheet().visible).is_false()


func test_alt_shows_the_tactical_view_while_held() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_runner.simulate_action_press("tactical_view")
	await _runner.simulate_frames(1)
	assert_bool(_board().tactical).is_true()
	assert_bool(_board().tactical_threats.has(_fighter().cell)).is_true()
	var token: TokenView = _scene.session.tokens[_goblin()]
	assert_str(token.label_text).contains("Indemne")
	assert_str((_scene.get_node("%HintLabel") as RichTextLabel).get_parsed_text()).is_equal(Texts.TACTICAL_LEGEND)
	_runner.simulate_action_release("tactical_view")
	await _runner.simulate_frames(1)
	assert_bool(_board().tactical).is_false()
	assert_str(token.label_text).is_empty()


func test_turn_budget_pips_follow_the_turn() -> void:
	await _start(FIGHTER_FIRST)
	assert_bool(_budget().action_available).is_true()
	assert_bool(_budget().bonus_available).is_true()
	assert_int(_budget().movement_left).is_equal(6)
	_flows().on_cell_clicked(_fighter().cell + Vector2i(2, 0))
	await _settle()
	assert_int(_budget().movement_left).is_equal(4)
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	assert_bool(_budget().action_available).is_false()


func test_hovering_dash_previews_the_extended_reach() -> void:
	await _start(FIGHTER_FIRST)
	_action_bar()._on_action_hovered(StandardAction.DASH, _action_button(StandardAction.DASH))
	assert_array(_board().reach_preview).is_not_empty()
	var far := _board().reach_preview[0]
	assert_bool(_board().reachable.has(far)).is_false()
	assert_bool(_action_tip().visible).is_true()
	assert_str(_action_tip().text()).contains("6 cases → 12 cases")
	# La souris quitte la ligne, loin de la bulle : l'aperçu s'efface tout
	# de suite, la bulle après un instant (le temps d'y amener la souris).
	_action_tip().linger = 0.0
	GlossaryLayer.pointer_override = Vector2(1, 1)
	_action_bar()._on_action_unhovered(_action_button(StandardAction.DASH))
	assert_array(_board().reach_preview).is_empty()
	await _runner.simulate_frames(2)
	GlossaryLayer.pointer_override = Vector2.INF
	assert_bool(_action_tip().visible).is_false()


func test_hovering_hide_shows_the_cells_out_of_sight() -> void:
	await _start(FIGHTER_FIRST)
	_action_bar()._on_action_hovered(HideAction.ID, _action_button(HideAction.ID))
	assert_array(_board().hiding_preview).is_equal(Stealth.hiding_cells(_state(), _fighter()))
	assert_str(_action_tip().text()).contains(Texts.PREVIEW_HIDE_CELLS)


func test_a_disabled_action_explains_why() -> void:
	await _start(FIGHTER_FIRST)
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	var dash := _action_button(StandardAction.DASH)
	assert_bool(dash.disabled).is_true()
	_action_bar()._on_action_hovered(StandardAction.DASH, dash)
	assert_str(_action_tip().text()).contains(
		Texts.reason(StandardAction.new(_fighter(), StandardAction.DASH).validate(_state()))
	)
	assert_str(_action_tip().text()).contains(Texts.COST_ACTION)


## Ticket #181 : l'Espace qui faisait défiler les actions adverses, ou
## finissait le tour du héros précédent, finissait aussi le tour suivant.
## Au début du tour d'un héros, la touche est ignorée un instant ; le bouton
## Fin de tour répond tout de suite.
func test_space_right_after_the_turn_starts_does_not_end_it() -> void:
	await _start(FIGHTER_FIRST, 100.0)
	_scene.end_turn_key_guard = 60.0
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_SPACE)
	await _runner.simulate_frames(2)
	assert_object(_state().active()).is_same(_fighter())
	_flows().on_end_turn_pressed()
	await _runner.simulate_frames(2)
	assert_object(_state().active()).is_same(_goblin())


## La souris quitte le plateau pour un panneau : l'interface garde le
## mouvement pour elle, mais la bulle se ferme quand même, et le
## rafraîchissement du tour suivant ne la rouvre pas.
func test_the_bubble_closes_when_the_mouse_leaves_the_board_for_a_panel() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	# En test, sans écran, le plateau ne lit pas la souris : on le place
	# sur le gobelin à la main.
	_board()._hover(_goblin().cell, _goblin().cell)
	assert_bool(_tooltip().visible).is_true()
	var panel: Control = _scene.get_node("Hud/Root/Layout/Middle/LeftColumn/CharacterPanel")
	var motion := InputEventMouseMotion.new()
	motion.position = panel.get_global_rect().get_center()
	_scene.get_viewport().push_input(motion)
	await _runner.simulate_frames(2)
	assert_that(_scene.session.hovered_cell).is_equal(CombatState.NO_CELL)
	assert_bool(_tooltip().visible).is_false()
	_hud().refresh()
	assert_bool(_tooltip().visible).is_false()


## Ticket #200 : quitter un combat le fait recommencer au prochain
## « Continuer » ; le menu Pause le dit sous « Retour au menu ».
func test_the_pause_menu_warns_that_leaving_restarts_the_fight() -> void:
	await _start(FIGHTER_FIRST)
	var pause: PauseMenu = _scene.get_node("PauseMenu")
	var warning: Label = pause.find_child("CombatRestartLabel", true, false)
	assert_object(warning).is_not_null()
	assert_str(warning.text).is_equal(Texts.COMBAT_RESTARTS)
