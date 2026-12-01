# Exemption temporaire (plan qualité 1.7.2) : à retirer au découpage de Q3.
# gdlint: disable=max-file-lines
## Scène de combat : déroulement d'un tour, fin de combat, pause.
##
## La scène est instanciée à la main pour lui donner des dés truqués avant son
## `_ready`, qui lance aussitôt l'initiative. Les clics sont simulés en
## appelant directement les gestionnaires du contrôleur : on teste ce qu'ils
## déclenchent, pas la conversion pixel → case (celle de BoardView).
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")
const CombatScene := preload("res://scenes/combat/combat.tscn")
## Embuscade : le Gobelin tente d'abord de se cacher (1 + 6 = 7, raté, pas
## de surprise). Puis l'initiative : le d20 du Guerrier, puis celui du Gobelin.
const FIGHTER_FIRST: Array[int] = [1, 20, 1]
const GOBLIN_FIRST: Array[int] = [1, 1, 20]
## Embuscade réussie (12 + 6 = 18) : Guerrier surpris (20 et 20), Gobelin
## caché (1 et 1). Le Guerrier commence quand même.
const AMBUSHED_FIGHTER_FIRST: Array[int] = [12, 20, 20, 1, 1]

const TEST_RECORD_PATH := "user://test_last_combat.json"

var _runner: GdUnitSceneRunner
var _scene: Node
var _saved_step: StringName
var _saved_party: Array[PartyMember]
var _saved_choices: Dictionary
var _saved_offer: CombatState.InspirationOffer
var _saved_speed: Settings.CombatSpeed


func before_test() -> void:
	# Sans étape d'histoire en cours, la scène se lance en mode autonome.
	_saved_step = GameState.current_step_id
	_saved_party = GameState.party
	GameState.current_step_id = &""
	# Réglages connus, quels que soient ceux du joueur : le jeu demande, sauf
	# pour Savage Attacker (meilleur jet gardé, pour ne pas brouiller les
	# tests de dégâts ; un test dédié vérifie la question).
	_saved_choices = Settings.choices.duplicate()
	_saved_offer = Settings.inspiration_offer
	for key: String in Settings.CHOICE_KEYS:
		Settings.choices[key] = Settings.Choice.ASK
	Settings.choices[Settings.SAVAGE_ATTACKER] = Settings.Choice.ALWAYS
	Settings.inspiration_offer = CombatState.InspirationOffer.ON_FAILURE
	# Allure d'avant la 1.7.1 : les tests attendent les animations en images.
	_saved_speed = Settings.combat_speed
	Settings.combat_speed = Settings.CombatSpeed.FAST


func after_test() -> void:
	get_tree().paused = false
	Autoplay.enabled = false
	Autoplay.replay = null
	if FileAccess.file_exists(TEST_RECORD_PATH):
		DirAccess.remove_absolute(TEST_RECORD_PATH)
	GameState.current_step_id = _saved_step
	GameState.party = _saved_party
	Settings.choices.assign(_saved_choices)
	Settings.inspiration_offer = _saved_offer
	Settings.combat_speed = _saved_speed


## Instancie la scène avec ces dés, sans délais, et attend la main du joueur
## (ou la fin du tour adverse).
func _start(dice: Array, enemy_delay := 0.0) -> void:
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("dice", _fixed_dice(dice))
	_scene.set("enemy_action_delay", enemy_delay)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	if enemy_delay == 0.0:
		await _settle()


# Piège GDScript : `[20, 1] + [6]` donne un Array non typé ; FixedDice attend
# un Array[int], d'où cette conversion.
func _fixed_dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _reaction_panel() -> Control:
	return _scene.get_node("%DecisionPanel")


func _state() -> CombatState:
	return _scene.get("state")


func _fighter() -> Combatant:
	return _state().combatants[0]


func _goblin() -> Combatant:
	return _state().combatants[1]


## Avance le jeu jusqu'à ce que le contrôleur attende le joueur ou que le
## combat soit fini. Échoue si cela prend plus de 15 s de jeu simulé.
func _settle() -> void:
	for _frame: int in 300:
		await _runner.simulate_frames(1, 50)
		if not _scene.get("_busy") and (_state().is_over or _scene.get_node("%ActionFlows").call("is_player_turn")):
			return
		if _reaction_panel().visible:
			return
	fail("Le combat ne rend jamais la main.")


## Place le Gobelin juste à droite du Guerrier, pour tester une attaque sans
## dépendre des déplacements.
func _put_goblin_next_to_fighter() -> void:
	var cell := _fighter().position + Vector2i(1, 0)
	assert_object(_state().combatant_at(cell)).is_null()
	_place_goblin(cell)
	# Embusqué, il tient son arc ; au contact, son cimeterre (sinon, pas
	# d'attaque d'opportunité : une réaction ne sort pas d'arme).
	_goblin().held.assign([_goblin().definition.weapon_by_id(&"scimitar")])


## Déplace le Gobelin dans le moteur et son pion avec lui : les clics visent
## les pions affichés.
func _place_goblin(cell: Vector2i) -> void:
	_goblin().position = cell
	var token: TokenView = _scene.get("_tokens")[_goblin()]
	token.cell = cell
	token.position = (_scene.get_node("%Board") as BoardView).cell_center(cell)


func test_combat_scene_starts() -> void:
	await _start(FIGHTER_FIRST)
	assert_int(_state().round).is_equal(1)
	assert_object(_state().active()).is_same(_fighter())
	assert_int(_state().combatants.size()).is_equal(2)


func test_player_moves_then_ends_turn_and_goblin_plays() -> void:
	# Des 1 naturels pour le Gobelin : il rate sa cachette et son tir.
	await _start(FIGHTER_FIRST + [1, 1, 1])
	var reachable := Movement.reachable_cells(_state())
	var destination := _fighter().position + Vector2i(1, 0)
	assert_bool(reachable.has(destination)).is_true()

	_scene.get_node("%ActionFlows").call("on_cell_clicked", destination)
	await _settle()
	assert_that(_fighter().position).is_equal(destination)
	assert_int(_state().movement_left).is_equal(_state().speed_in_squares(_fighter()) - 1)

	var goblin_start := _goblin().position
	_scene.get_node("%ActionFlows").call("on_end_turn_pressed")
	await _settle()
	# Le Gobelin a joué son tour, puis la main revient au Guerrier au round 2.
	assert_that(_goblin().position).is_not_equal(goblin_start)
	assert_object(_state().active()).is_same(_fighter())
	assert_int(_state().round).is_equal(2)


func test_refused_click_explains_why() -> void:
	await _start(FIGHTER_FIRST)
	var far := Vector2i(11, 7)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", far)
	await _runner.simulate_frames(1)
	var hint: Label = _scene.get_node("%HintLabel")
	assert_str(hint.text).is_equal(Texts.reason(MoveAction.new(_fighter(), far).validate(_state())))
	assert_str(hint.text).is_not_empty()


func test_standalone_victory_shows_result_panel() -> void:
	# Coup critique (20 naturel) puis 4d6 à 6, deux fois (Savage Attacker) :
	# 27 dégâts, le Gobelin tombe.
	await _start(FIGHTER_FIRST + [20, 6, 6, 6, 6, 6, 6, 6, 6])
	_put_goblin_next_to_fighter()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	await _settle()
	assert_bool(_state().is_over).is_true()
	assert_int(_state().winner).is_equal(Combatant.Side.PLAYER)
	assert_bool((_scene.get_node("%ResultPanel") as Control).visible).is_true()
	assert_str((_scene.get_node("%ResultLabel") as Label).text).is_equal(Texts.VICTORY)


func test_story_victory_reports_remaining_hp_without_result_panel() -> void:
	GameState.current_step_id = &"goblin_ambush"
	var definitions := GameState.party_definitions()
	var fighter := PartyMember.fresh(definitions[0])
	fighter.hp = 7
	fighter.second_wind_uses = 1
	fighter.heroic_inspiration = false
	var party: Array[PartyMember] = [fighter, PartyMember.fresh(definitions[1])]
	GameState.party = party
	var reported: Array = []
	_scene = auto_free(CombatScene.instantiate())
	# Embuscade : le gobelin, en vue du Roublard, ne peut pas se cacher.
	# Initiative : Guerrier 20, Roublard 2, gobelin 1. Puis un 20 naturel du
	# Guerrier et des dégâts (4d6+3 deux fois, Savage Attacker).
	_scene.set("dice", _fixed_dice([20, 2, 1, 20, 6, 6, 6, 6, 6, 6, 6, 6]))
	_scene.set("end_delay", 0.0)
	_scene.set(
		"on_story_end",
		func(outcome: int, survivors: Array[Combatant]) -> void:
			reported.append([outcome, survivors[0].hp, survivors.size()])
	)
	_runner = scene_runner(_scene)
	await _settle()
	# Le groupe de l'histoire : Guerrier et Roublard. Alert : on refuse.
	assert_int(_state().party().size()).is_equal(2)
	assert_bool(_reaction_panel().visible).is_true()
	_scene.get_node("%DecisionNoButton").emit_signal("pressed")
	await _settle()
	# Les PV et ressources restants de l'histoire sont repris.
	assert_int(_fighter().hp).is_equal(7)
	assert_int(_fighter().second_wind_uses).is_equal(1)
	assert_bool(_fighter().heroic_inspiration).is_false()

	var goblin := _state().combatants[2]
	var cell := _fighter().position + Vector2i(1, 0)
	if _state().combatant_at(cell) != null:
		cell = _fighter().position + Vector2i(0, -1)
	goblin.position = cell
	var token: TokenView = _scene.get("_tokens")[goblin]
	token.cell = cell
	_scene.get_node("%ActionFlows").call("on_cell_clicked", goblin.position)
	await _settle()
	await _runner.simulate_frames(2)
	assert_array(reported).is_equal([[GameState.Outcome.VICTORY, 7, 2]])
	assert_bool((_scene.get_node("%ResultPanel") as Control).visible).is_false()


func test_pause_freezes_the_enemy_turn() -> void:
	await _start(GOBLIN_FIRST + [1, 1, 1], 0.5)
	await _runner.simulate_frames(2)
	var goblin_start := _goblin().position
	assert_object(_state().active()).is_same(_goblin())

	get_tree().paused = true
	await _runner.simulate_frames(40, 100)
	assert_that(_goblin().position).is_equal(goblin_start)
	assert_object(_state().active()).is_same(_goblin())

	get_tree().paused = false
	await _settle()
	assert_that(_goblin().position).is_not_equal(goblin_start)
	assert_object(_state().active()).is_same(_fighter())


func test_every_engine_event_has_a_display() -> void:
	await _start(FIGHTER_FIRST)
	var handlers: Dictionary = (_scene.get_node("%EventPlayer") as EventPlayer).handlers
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
	var buttons: Dictionary = _scene.get("_action_buttons")
	for kind: StringName in StandardAction.ALL:
		assert_bool((buttons[kind] as Button).disabled).is_true()
	assert_bool((buttons[Texts.SECOND_WIND_ID] as Button).disabled).is_false()


func test_goblin_reacts_when_the_fighter_walks_away() -> void:
	# 1 naturel : l'attaque d'opportunité du Gobelin rate.
	await _start(FIGHTER_FIRST + [1])
	_put_goblin_next_to_fighter()
	var away := _fighter().position + Vector2i(-1, 0)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", away)
	await _settle()
	assert_that(_fighter().position).is_equal(away)
	assert_bool(_goblin().reaction_available).is_false()
	assert_bool(_reaction_panel().visible).is_false()


## Le tour du Gobelin est mis en attente (long délai), puis on le fait
## s'éloigner du Guerrier directement dans le moteur, pour tester la question
## posée au joueur sans dépendre des choix de l'IA.
func _goblin_walks_away_from_fighter(dice: Array) -> void:
	await _start(GOBLIN_FIRST + dice, 100.0)
	await _runner.simulate_frames(2)
	_put_goblin_next_to_fighter()
	# (3,5) : libre, et le premier pas sort déjà de l'allonge du Guerrier en (1,3).
	var away := _goblin().position + Vector2i(1, 2)
	MoveAction.new(_goblin(), away).execute(_state(), _scene.get("dice"))
	assert_object(_state().pending).is_not_null()
	_scene.call("_resolve_decisions")
	await _runner.simulate_frames(2)


func test_player_is_asked_and_accepts_the_opportunity_attack() -> void:
	# 15 + 5 = 20 contre CA 15, touché ; 2d6+3 avec 1 et 1, relevés à 3 par
	# Great Weapon Fighting, deux fois (Savage Attacker) : 9 dégâts.
	await _goblin_walks_away_from_fighter([15, 1, 1, 1, 1])
	assert_bool(_reaction_panel().visible).is_true()
	var question: Label = _scene.get_node("%DecisionQuestionLabel")
	# L'épée en main, la frappe à mains nues, Agripper, Pousser : au choix.
	assert_str(question.text).contains(PromptTexts.reaction_weapon_prompt(_goblin()))

	_runner.simulate_key_pressed(KEY_1)
	await _runner.simulate_frames(40, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_fighter().reaction_available).is_false()
	assert_object(_state().pending).is_null()


func test_player_can_decline_the_opportunity_attack() -> void:
	await _goblin_walks_away_from_fighter([])
	_runner.simulate_key_pressed(KEY_N)
	await _runner.simulate_frames(40, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_int(_goblin().hp).is_equal(10)
	assert_bool(_fighter().reaction_available).is_true()
	assert_object(_state().pending).is_null()


func test_opportunity_attack_set_to_never_is_declined_without_asking() -> void:
	Settings.choices[Settings.OPPORTUNITY_ATTACK] = Settings.Choice.NEVER
	await _goblin_walks_away_from_fighter([])
	await _runner.simulate_frames(5, 50)
	assert_bool(_reaction_panel().visible).is_false()
	assert_bool(_fighter().reaction_available).is_true()
	assert_object(_state().pending).is_null()


func test_savage_attacker_asks_which_roll_to_keep() -> void:
	Settings.choices[Settings.SAVAGE_ATTACKER] = Settings.Choice.ASK
	# 15 + 5 = 20 : touché. Jets : 4 + 4 + 3 = 11, puis 6 + 6 + 3 = 15.
	await _start(FIGHTER_FIRST + [15, 4, 4, 6, 6])
	_put_goblin_next_to_fighter()
	_goblin().hp = 30
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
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
	# 2 + 5 = 7 : raté. Relance : 15, touché, 2d6 à 4 et 4 deux fois : 11.
	await _start(FIGHTER_FIRST + [2, 15, 4, 4, 4, 4])
	_put_goblin_next_to_fighter()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	var question: Label = _scene.get_node("%DecisionQuestionLabel")
	assert_str(question.text).contains("Relancer")

	_runner.simulate_key_pressed(KEY_O)
	await _settle()
	assert_bool(_fighter().heroic_inspiration).is_false()
	assert_bool(_state().is_over).is_true()


func test_choosing_the_javelin_throws_it_at_range() -> void:
	# 15 + 5 : touché à 25 ft ; 1d6 à 1 et 1 (Savage Attacker) : 4 dégâts.
	await _start(FIGHTER_FIRST + [15, 1, 1])
	_place_goblin(_fighter().position + Vector2i(5, 1))
	var javelin: WeaponDef = _fighter().definition.weapons[2]
	_scene.get_node("%ActionBar").call("on_weapon_pressed", javelin)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	await _settle()
	assert_int(_fighter().quantity(javelin)).is_equal(7)
	assert_int(_goblin().hp).is_equal(6)
	assert_bool(Effects.has_effect(_state(), _goblin(), Effect.SLOWED)).is_true()


func test_ambush_shows_the_hidden_goblin_as_a_ghost_until_found() -> void:
	await _start(AMBUSHED_FIGHTER_FIRST + [20])
	var token: TokenView = _scene.get("_tokens")[_goblin()]
	assert_bool(Stealth.is_hidden(_state(), _goblin())).is_true()
	assert_bool(token.is_ghost).is_true()
	# Chercher (touche 5) : 20 + 3 = 23, au-dessus de sa Discrétion (18).
	_runner.simulate_key_pressed(KEY_5)
	await _settle()
	assert_bool(Stealth.is_hidden(_state(), _goblin())).is_false()
	assert_bool(token.is_ghost).is_false()


func test_clicking_the_ghost_attacks_blindly() -> void:
	# Désavantage : 10 et 10, 15 contre CA 15 : touché. 2d6 + 3 deux fois
	# (Savage Attacker), tout à 6 : 15 dégâts, le Gobelin meurt.
	await _start(AMBUSHED_FIGHTER_FIRST + [10, 10, 6, 6, 6, 6])
	var cell := _fighter().position + Vector2i(1, 0)
	_place_goblin(cell)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", cell)
	await _settle()
	assert_bool(_goblin().is_dead).is_true()
	assert_bool(_state().is_over).is_true()


func test_unconscious_player_turn_passes_with_a_death_save() -> void:
	# Le Gobelin tire sur le Guerrier inconscient et rate (1), puis le
	# troisième succès (10) stabilise le Guerrier : défaite.
	await _start(FIGHTER_FIRST + [1, 10])
	HitPoints.apply_damage(_state(), _fighter(), 12, DamageType.Type.SLASHING)
	_fighter().death_save_successes = 2
	_scene.call("_continue")
	await _settle()
	assert_bool(_fighter().is_stable).is_true()
	assert_bool(_state().is_over).is_true()
	assert_str((_scene.get_node("%ResultLabel") as Label).text).is_equal(Texts.DEFEAT)


func _tooltip() -> BoardTooltip:
	return _scene.get("_tooltip")


func _board() -> BoardView:
	return _scene.get_node("%Board")


func test_hovering_an_enemy_shows_the_tooltip_with_hit_chance() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _goblin().position)
	assert_bool(_tooltip().visible).is_true()
	var text := _tooltip().text()
	assert_str(text).contains("Gobelin guerrier · CA 15")
	assert_str(text).contains("Indemne · au contact")
	# Épée + 5 contre CA 15 : 55 %, 2d6 + 3 avec Great Weapon Fighting.
	assert_str(text).contains("55 % pour toucher · 9 à 15 dégâts")


func test_enemy_hit_points_are_approximate_until_the_monster_is_studied() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_goblin().hp = 7
	var token: TokenView = (_scene.get("_tokens") as Dictionary)[_goblin()]
	assert_bool(token.exact_hp).is_false()
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _goblin().position)
	assert_str(_tooltip().text()).contains("Blessé")
	assert_str(_tooltip().text()).not_contains("7 / 10")
	# Étudié : ses PV s'affichent en chiffres.
	_state().known_monsters.append(_goblin().definition.id)
	_scene.call("_on_knowledge_changed")
	assert_bool(token.exact_hp).is_true()
	assert_str(_tooltip().text()).contains("PV 7 / 10")


func test_an_unknown_monster_sheet_hides_its_attacks_and_traits() -> void:
	await _start(FIGHTER_FIRST)
	var sheet := HudTexts.combatant_sheet(_goblin(), _state(), true, false)
	assert_str(sheet).contains(Texts.SHEET_UNKNOWN).not_contains("au toucher")
	assert_str(sheet).contains("CA 15")
	_state().known_monsters.append(_goblin().definition.id)
	sheet = HudTexts.combatant_sheet(_goblin(), _state(), true, true)
	assert_str(sheet).not_contains(Texts.SHEET_UNKNOWN).contains("au toucher")


func test_hovering_open_grass_shows_only_the_path_cost() -> void:
	await _start(FIGHTER_FIRST)
	var next := _fighter().position + Vector2i(1, 0)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", next)
	assert_bool(_tooltip().visible).is_false()
	assert_int(_board().path_cost).is_equal(1)
	assert_array(_board().path_preview).contains_exactly([next])


func test_hovering_a_tree_explains_its_rule() -> void:
	await _start(FIGHTER_FIRST)
	var tree: Vector2i = _state().encounter.blocked_cells[0]
	_scene.get_node("%HoverPreview").call("on_cell_hovered", tree)
	assert_bool(_tooltip().visible).is_true()
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_NAMES[CellInfo.Terrain.OBSTACLE])
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_RULES[CellInfo.Terrain.OBSTACLE])


func test_hovering_undergrowth_explains_its_rule_and_counts_double() -> void:
	await _start(FIGHTER_FIRST)
	var brush: Vector2i = _state().encounter.difficult_cells[0]
	_scene.get_node("%HoverPreview").call("on_cell_hovered", brush)
	assert_str(_tooltip().text()).contains(Texts.TERRAIN_RULES[CellInfo.Terrain.DIFFICULT])
	var path := Movement.find_path(_state(), _fighter(), brush)
	assert_int(_board().path_cost).is_equal(Movement.path_cost(_state(), _fighter(), path))
	assert_int(_board().path_cost).is_greater(path.size())


func test_path_out_of_reach_warns_of_an_opportunity_attack() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	var away := _fighter().position + Vector2i(-1, 0)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", away)
	assert_str(_tooltip().text()).contains("Attaque d'opportunité de Gobelin guerrier")
	assert_bool(_board().path_warning).is_true()
	assert_bool(_board().threat_preview.has(_fighter().position)).is_true()


func test_aiming_from_afar_draws_the_line_of_fire() -> void:
	await _start(FIGHTER_FIRST)
	_place_goblin(Vector2i(5, 6))
	var javelin: WeaponDef = null
	for weapon in _fighter().definition.weapons:
		if weapon.id == &"javelin":
			javelin = weapon
	_scene.get_node("%ActionBar").call("on_weapon_pressed", javelin)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _goblin().position)
	assert_array(_board().aim).contains_exactly([_fighter().position, _goblin().position])
	assert_str(_tooltip().text()).contains("Javelot")


func test_tooltip_hides_when_leaving_the_board() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _goblin().position)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", BoardView.NO_CELL)
	assert_bool(_tooltip().visible).is_false()


func _sheet() -> CombatantSheet:
	return _scene.get("_sheet")


func test_right_click_opens_the_enemy_sheet_and_escape_closes_it() -> void:
	await _start(FIGHTER_FIRST)
	_scene.get_node("%HoverPreview").call("on_cell_right_clicked", _goblin().position)
	assert_bool(_sheet().visible).is_true()
	var text := _sheet().text()
	assert_str(text).contains("Gobelin guerrier")
	assert_str(text).contains("Cimeterre")
	assert_str(text).contains("Arc court")
	# Pas encore étudié : ses capacités restent inconnues.
	assert_str(text).not_contains(Texts.TRAIT_NAMES[CharacterDef.NIMBLE_ESCAPE]).contains(Texts.SHEET_UNKNOWN)
	# Échap ferme la fiche sans ouvrir le menu pause.
	_runner.simulate_action_pressed("ui_cancel")
	await _runner.simulate_frames(2)
	assert_bool(_sheet().visible).is_false()
	assert_bool(get_tree().paused).is_false()


func test_sheet_explains_effects() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED))
	_scene.get_node("%HoverPreview").call("on_cell_right_clicked", _goblin().position)
	assert_str(_sheet().text()).contains(Texts.EFFECT_DESCRIPTIONS[Effect.PRONE])


func test_no_sheet_for_a_hidden_enemy() -> void:
	await _start(FIGHTER_FIRST)
	Effects.add_effect(_state(), Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 20))
	_scene.get_node("%HoverPreview").call("on_cell_right_clicked", _goblin().position)
	assert_bool(_sheet().visible).is_false()


func test_alt_shows_the_tactical_view_while_held() -> void:
	await _start(FIGHTER_FIRST)
	_put_goblin_next_to_fighter()
	_runner.simulate_action_press("tactical_view")
	await _runner.simulate_frames(1)
	assert_bool(_board().tactical).is_true()
	assert_bool(_board().tactical_threats.has(_fighter().position)).is_true()
	var token: TokenView = (_scene.get("_tokens") as Dictionary)[_goblin()]
	assert_str(token.label_text).contains("Indemne")
	assert_str((_scene.get_node("%HintLabel") as Label).text).is_equal(Texts.TACTICAL_LEGEND)
	_runner.simulate_action_release("tactical_view")
	await _runner.simulate_frames(1)
	assert_bool(_board().tactical).is_false()
	assert_str(token.label_text).is_empty()


func _budget() -> TurnBudget:
	return (_scene.get_node("%CharacterPanel") as CharacterPanel).budget


func _action_button(id: StringName) -> Button:
	return (_scene.get("_action_buttons") as Dictionary)[id]


func _action_tip() -> BoardTooltip:
	return _scene.get("_action_tip")


func test_turn_budget_pips_follow_the_turn() -> void:
	await _start(FIGHTER_FIRST)
	assert_bool(_budget().action_available).is_true()
	assert_bool(_budget().bonus_available).is_true()
	assert_int(_budget().movement_left).is_equal(6)
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _fighter().position + Vector2i(2, 0))
	await _settle()
	assert_int(_budget().movement_left).is_equal(4)
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	assert_bool(_budget().action_available).is_false()


func test_hovering_dash_previews_the_extended_reach() -> void:
	await _start(FIGHTER_FIRST)
	_scene.get_node("%ActionBar").call("on_action_hovered", StandardAction.DASH, _action_button(StandardAction.DASH))
	assert_array(_board().reach_preview).is_not_empty()
	var far := _board().reach_preview[0]
	assert_bool(_board().reachable.has(far)).is_false()
	assert_bool(_action_tip().visible).is_true()
	assert_str(_action_tip().text()).contains("6 cases → 12 cases")
	_scene.get_node("%ActionBar").call("on_action_unhovered", _action_button(StandardAction.DASH))
	assert_array(_board().reach_preview).is_empty()
	assert_bool(_action_tip().visible).is_false()


func test_hovering_hide_shows_the_cells_out_of_sight() -> void:
	await _start(FIGHTER_FIRST)
	_scene.get_node("%ActionBar").call("on_action_hovered", HideAction.ID, _action_button(HideAction.ID))
	assert_array(_board().hiding_preview).is_equal(Stealth.hiding_cells(_state(), _fighter()))
	assert_str(_action_tip().text()).contains(Texts.PREVIEW_HIDE_CELLS)


func test_a_disabled_action_explains_why() -> void:
	await _start(FIGHTER_FIRST)
	_runner.simulate_key_pressed(KEY_3)
	await _settle()
	var dash := _action_button(StandardAction.DASH)
	assert_bool(dash.disabled).is_true()
	_scene.get_node("%ActionBar").call("on_action_hovered", StandardAction.DASH, dash)
	assert_str(_action_tip().text()).contains(
		Texts.reason(StandardAction.new(_fighter(), StandardAction.DASH).validate(_state()))
	)
	assert_str(_action_tip().text()).contains(Texts.COST_ACTION)


func _command_bar() -> CommandBar:
	return _scene.get_node("%CommandBar")


## Touche affichée dans le badge d'un bouton de la barre.
func _badge(button: Button) -> String:
	return (button.get_node("KeyBadge") as Label).text


func test_situational_actions_show_only_when_they_apply() -> void:
	await _start(FIGHTER_FIRST)
	for id: StringName in [
		StandUpAction.ID, SearchAction.ID, InteractAction.PICK_UP_ID, EscapeGrappleAction.ID, ReleaseGrappleAction.ID
	]:
		assert_bool(_action_button(id).visible).override_failure_message(str(id)).is_false()
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _fighter(), _fighter(), Effect.Expiry.UNTIL_REMOVED))
	_state().ground.append(GroundItem.new(_fighter().definition.weapons[0], _fighter().position + Vector2i(1, 0)))
	_scene.get_node("%CombatHud").call("refresh")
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
	var weapon: WeaponDef = _scene.get("_weapon")
	assert_object(_command_bar().attack_button.icon).is_same(Icons.of(weapon.id))
	var buttons: Dictionary = _scene.get("_weapon_buttons")
	for each: WeaponDef in buttons:
		assert_object((buttons[each] as Button).icon).is_same(Icons.of(each.id))
	assert_object(_action_button(ReadyAction.ID).icon).is_same(Icons.of(ReadyAction.ID))


func test_a_crowded_bar_shows_icons_only() -> void:
	await _start(FIGHTER_FIRST)
	# À terre près d'une arme : Se relever et Ramasser s'ajoutent aux cinq
	# actions courantes du Guerrier.
	Effects.add_effect(_state(), Effect.new(Effect.PRONE, _fighter(), _fighter(), Effect.Expiry.UNTIL_REMOVED))
	_state().ground.append(GroundItem.new(_fighter().definition.weapons[0], _fighter().position + Vector2i(1, 0)))
	_scene.get_node("%CombatHud").call("refresh")
	await _runner.simulate_frames(1)
	var bar := _command_bar()
	assert_bool(bar.is_compact()).is_true()
	var disengage := _action_button(StandardAction.DISENGAGE)
	assert_str(disengage.text).is_empty()
	assert_object(disengage.icon).is_not_null()
	# Le nom reste dans la bulle.
	_scene.get_node("%ActionBar").call("on_action_hovered", StandardAction.DISENGAGE, disengage)
	assert_str(_action_tip().text()).contains(Texts.action_name(StandardAction.DISENGAGE))
	# Debout, l'arme ramassée ailleurs : les noms reviennent.
	Effects.remove_effect(_state(), _fighter(), Effect.PRONE)
	_state().ground.clear()
	_scene.get_node("%CombatHud").call("refresh")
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
		_scene.call("_command", member)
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
	assert_bool((_scene.get("_action_buttons") as Dictionary).has(Texts.SECOND_WIND_ID)).is_false()


func test_the_attack_flyout_changes_the_weapon() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	bar.attack_button.pressed.emit()
	assert_bool(bar.is_flyout_open()).is_true()
	var javelin: WeaponDef = null
	for weapon in _fighter().definition.weapons:
		if weapon.id == &"javelin":
			javelin = weapon
	var buttons: Dictionary = _scene.get("_weapon_buttons")
	(buttons[javelin] as Button).pressed.emit()
	assert_bool(bar.is_flyout_open()).is_false()
	assert_object(_scene.get("_weapon")).is_same(javelin)
	assert_str(bar.attack_button.text).contains(HudTexts.weapon_button(_fighter(), javelin))


func test_weapon_keys_work_with_the_flyout_closed() -> void:
	await _start(FIGHTER_FIRST)
	var weapons := _fighter().definition.weapons
	# Q W E par position : la troisième arme.
	_runner.simulate_key_pressed(KEY_E)
	await _runner.simulate_frames(1)
	assert_object(_scene.get("_weapon")).is_same(weapons[2])
	assert_bool(_command_bar().is_flyout_open()).is_false()


func test_the_more_flyout_holds_ready_help_and_interact() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	for id: StringName in [ReadyAction.ID, HelpAction.ID, InteractAction.ID]:
		assert_bool(bar.in_flyout(_action_button(id))).override_failure_message(str(id)).is_true()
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
	assert_object(responses[0].icon).is_same(Icons.of(_fighter().definition.weapons[0].id))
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
	var plan := Readying.readied_plan(_state(), _fighter())
	assert_object(plan).is_not_null()
	assert_str(plan.response).is_equal(ReadyAction.ATTACK)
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
	assert_str(Readying.readied_plan(_state(), _fighter()).response).is_equal(StandardAction.DISENGAGE)


func _hint() -> String:
	return (_scene.get_node("%HintLabel") as Label).text


func test_escape_at_the_first_ready_step_gives_up() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	_runner.simulate_key_pressed(KEY_9)
	await _runner.simulate_frames(2)
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _settle()
	assert_bool(bar.is_choosing()).is_false()
	assert_object(Readying.readied_plan(_state(), _fighter())).is_null()
	assert_bool(_state().action_used).is_false()


func test_knock_out_is_an_attack_option() -> void:
	await _start(FIGHTER_FIRST)
	var bar := _command_bar()
	assert_bool(_fighter().lethal).is_true()
	assert_bool(bar.attack_note.visible).is_false()
	# Touche X, volet fermé ou non : assommer plutôt que tuer.
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_false()
	assert_bool(bar.attack_note.visible).is_true()
	assert_str(bar.attack_note.text).is_equal(Texts.KNOCK_OUT)
	assert_bool((_scene.get("_knock_out_button") as Button).button_pressed).is_true()
	_runner.simulate_key_pressed(KEY_X)
	await _settle()
	assert_bool(_fighter().lethal).is_true()
	assert_bool(bar.attack_note.visible).is_false()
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
	_scene.get_node("%ActionBar").call("on_action_hovered", HideAction.ID, hide)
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
	_scene.get_node("%ActionBar").call("on_action_hovered", ReadyAction.ID, ready)
	await _runner.simulate_frames(2)
	assert_float(tip.get_global_rect().end.y).is_less_equal(_command_bar().open_flyout_rect().position.y)


func test_cursor_shows_what_a_click_would_do() -> void:
	await _start(FIGHTER_FIRST)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _fighter().position + Vector2i(1, 0))
	assert_int(_scene.get_node("%HoverPreview").get("_cursor_shape")).is_equal(Input.CURSOR_POINTING_HAND)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", Vector2i(11, 7))
	assert_int(_scene.get_node("%HoverPreview").get("_cursor_shape")).is_equal(Input.CURSOR_FORBIDDEN)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", BoardView.NO_CELL)
	assert_int(_scene.get_node("%HoverPreview").get("_cursor_shape")).is_equal(Input.CURSOR_ARROW)


func test_hint_reminds_the_gestures_on_the_player_turn() -> void:
	await _start(FIGHTER_FIRST)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _fighter().position + Vector2i(1, 0))
	assert_str((_scene.get_node("%HintLabel") as Label).text).is_equal(Texts.TACTICAL_HINT)
	# Après les premiers rounds, la ligne se tait (le rappel est dans le menu
	# Pause, page « Commandes »).
	_state().round = 3
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _fighter().position + Vector2i(0, 1))
	assert_str((_scene.get_node("%HintLabel") as Label).text).is_empty()


func test_a_refusal_shows_in_red_then_fades() -> void:
	await _start(FIGHTER_FIRST)
	var hint: Label = _scene.get_node("%HintLabel")
	# Foncer deux fois : la seconde est refusée (action déjà utilisée).
	_runner.simulate_key_pressed(KEY_1)
	await _settle()
	# (sa touche ne fait rien, son bouton étant grisé : on la tente
	# directement, comme un clic refusé).
	_scene.call("_perform", StandardAction.new(_fighter(), StandardAction.DASH))
	await _runner.simulate_frames(2)
	assert_str(hint.text).is_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	assert_that(hint.get_theme_color(&"font_color")).is_equal(Palette.DANGER)
	# Le survol ne l'efface pas ; le délai, si.
	_scene.get_node("%HoverPreview").call("on_cell_hovered", _fighter().position + Vector2i(1, 0))
	assert_str(hint.text).is_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	await get_tree().create_timer(3.3).timeout
	assert_str(hint.text).is_not_equal(Texts.reason(Action.ACTION_ALREADY_USED))
	assert_that(hint.get_theme_color(&"font_color")).is_not_equal(Palette.DANGER)


func test_hovering_during_the_enemy_turn_keeps_its_message() -> void:
	# Le Gobelin commence, avec une pause avant chaque action.
	await _start(GOBLIN_FIRST, 1.0)
	await _runner.simulate_frames(3)
	var hint: Label = _scene.get_node("%HintLabel")
	assert_str(hint.text).is_equal(Texts.ENEMY_TURN)
	_scene.get_node("%HoverPreview").call("on_cell_hovered", Vector2i(2, 2))
	assert_str(hint.text).is_equal(Texts.ENEMY_TURN)


func test_hit_shows_floating_damage() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	_put_goblin_next_to_fighter()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	# Élan puis clignotement (environ 0,45 s), puis le « −9 » apparaît.
	await _runner.simulate_frames(12, 50)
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
	# Le plateau suit la zone que l'interface lui réserve.
	var area: Control = _scene.get_node("%BoardArea")
	assert_that(board.position).is_equal(area.global_position)


func test_combat_plays_its_music_and_hit_sounds() -> void:
	await _start(FIGHTER_FIRST + [15, 1, 1, 1, 1])
	assert_object(AudioManager.current_music()).is_same(AudioManager.COMBAT_MUSIC)
	_put_goblin_next_to_fighter()
	_scene.get_node("%ActionFlows").call("on_cell_clicked", _goblin().position)
	await _settle()
	assert_str(AudioManager.last_effect).is_equal(AudioManager.HIT)


func test_demo_mode_plays_the_same_fight_as_the_simulator() -> void:
	const Scenarios := preload("res://tests/helpers/combat_scenarios.gd")
	Autoplay.enabled = true
	Autoplay.seed_value = 1
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	for _frame: int in 600:
		await _runner.simulate_frames(1, 50)
		if _state().is_over:
			break
	assert_bool(_state().is_over).is_true()
	# Même graine : la scène et le simulateur jouent le même combat.
	var sim := Scenarios.play(1)
	assert_int(_state().round).is_equal(sim.state.round)
	assert_int(_fighter().hp).is_equal(sim.state.combatants[0].hp)
	assert_int(_goblin().hp).is_equal(sim.state.combatants[1].hp)
	assert_int(_state().winner).is_equal(sim.state.winner)


func test_player_choices_are_recorded_with_the_seed() -> void:
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("seed_value", 5)
	_scene.set("record_path", TEST_RECORD_PATH)
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	await _settle()
	if _state().active() == _fighter() and not _state().is_over:
		_scene.get_node("%ActionFlows").call("on_end_turn_pressed")
		await _settle()
	var recorded := CombatRecord.from_json(FileAccess.get_file_as_string(TEST_RECORD_PATH))
	assert_object(recorded).is_not_null()
	assert_int(recorded.seed_value).is_equal(5)
	assert_str(recorded.encounter_id).is_equal(&"goblin_ambush")
	assert_int(recorded.party.size()).is_equal(1)
	assert_int(recorded.party[0].hp).is_equal(12)
	assert_bool(recorded.entries.has({"type": EndTurnAction.RECORD})).is_true()


func test_replay_mode_reproduces_the_recorded_combat() -> void:
	const RecordedGames := preload("res://tests/helpers/recorded_games.gd")
	var recorded := RecordedGames.record(4)
	Autoplay.replay = recorded
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 100.0)
	_runner = scene_runner(_scene)
	for _frame: int in 900:
		await _runner.simulate_frames(1, 50)
		if _state().is_over:
			break
	assert_bool(_state().is_over).is_true()
	assert_dict(CombatRecord.outcome_of(_state())).is_equal(recorded.outcome)


# --- Groupe de plusieurs personnages -------------------------------------------


## Deux Guerriers en (0, 0) et (1, 0), un gobelin sans arc ni cachette au
## loin. Initiative : 20 et 15 pour les Guerriers, 1 pour le gobelin.
func _start_party(party_ids: Array[StringName] = [&"fighter_lvl1", &"fighter_lvl1"]) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = party_ids
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("encounter_override", Fixtures.party_encounter(Vector2i(12, 8), starts, enemies))
	_scene.set("party_ids", ids)
	_scene.set("dice", _fixed_dice([20, 15, 1]))
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	await _settle()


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


func _initiative_bar() -> InitiativeBar:
	return _scene.get_node("%InitiativeBar")


func _last_roll() -> LastRollPanel:
	return _scene.get_node("%LastRollPanel")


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


## Guerrier et Roublard, puis le gobelin de base au loin. Dés : Guerrier 2
## (+1), Roublard 15 (+5), gobelin 1 (+2).
func _start_fighter_and_rogue() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = [&"fighter_lvl1", &"rogue_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("encounter_override", Fixtures.party_encounter(Vector2i(12, 8), starts, enemies))
	_scene.set("party_ids", ids)
	_scene.set("dice", _fixed_dice([2, 15, 1]))
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	await _settle()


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


## Deux Guerriers, le premier joue ; `extra` : dés après l'initiative.
func _start_two_fighters(extra: Array) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var enemies: Array[Vector2i] = [Vector2i(11, 7)]
	var ids: Array[StringName] = [&"fighter_lvl1", &"fighter_lvl1"]
	_scene = auto_free(CombatScene.instantiate())
	_scene.set("encounter_override", Fixtures.party_encounter(Vector2i(12, 8), starts, enemies))
	_scene.set("party_ids", ids)
	_scene.set("dice", _fixed_dice([20, 15, 1] + extra))
	_scene.set("enemy_action_delay", 0.0)
	_scene.set("end_delay", 0.0)
	_runner = scene_runner(_scene)
	await _settle()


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
		if _scene.get_node("%ActionFlows").call("is_player_turn"):
			break
		if _scene.get("_awaiting_step"):
			_runner.simulate_key_pressed(KEY_SPACE)
		await _runner.simulate_frames(10, 20)
	assert_bool(_scene.get_node("%ActionFlows").call("is_player_turn")).is_true()


func test_the_pace_scales_the_enemy_pause() -> void:
	Settings.combat_speed = Settings.CombatSpeed.SLOW
	assert_float(Settings.pace()).is_equal(3.0)
	Settings.combat_speed = Settings.CombatSpeed.FAST
	assert_float(Settings.pace()).is_equal(1.0)
