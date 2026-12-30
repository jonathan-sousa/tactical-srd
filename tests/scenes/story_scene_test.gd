## Écran du récit : répliques lettre par lettre (Entrée pour tout afficher
## puis passer à la suivante), puis les choix du passage, qui tente un test,
## ses questions, le repos, le combat et la fin.
extends GdUnitTestSuite

const StoryScene := preload("res://scenes/story/story.tscn")
const TestFiles := preload("res://tests/helpers/test_files.gd")
const FixedDice := preload("res://tests/helpers/fixed_dice.gd")

## Le récit sauvegarde la partie : jamais dans la vraie sauvegarde.
var _save_path := TestFiles.user_path("story_save.json")
var _runner: GdUnitSceneRunner
var _scene: StoryScreen
var _lines: Array[DialogueLine]
var _saved_run: StoryRun
var _saved_completed: bool
var _saved_automatic_choices: bool
var _real_save_path: String
## Scènes que SceneRouter aurait ouvertes.
var _opened: Array[String] = []


func before_test() -> void:
	# Ce que les tests du récit changent dans les autoloads, remis en place
	# par after_test même si un test échoue en route.
	_saved_run = GameState.run
	_saved_completed = GameState.story_completed
	_saved_automatic_choices = Settings.automatic_choices
	_real_save_path = SaveManager.path
	SaveManager.path = _save_path
	SceneRouter.fade_duration = 0.01
	SceneRouter.on_open = func(scene_path: String) -> void: _opened.append(scene_path)
	_lines = DataRegistry.load_from().campaign(&"goblins").passage(&"intro").lines


func after_test() -> void:
	SceneRouter.on_open = Callable()
	SceneRouter.fade_duration = SceneRouter.FADE_DURATION
	_opened.clear()
	GameState.run = _saved_run
	GameState.story_completed = _saved_completed
	GameState.story_dice = null
	Settings.automatic_choices = _saved_automatic_choices
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)
	SaveManager.path = _real_save_path
	SaveManager.reload()


## L'écran sur des répliques seules, hors d'une partie.
func _open_lines() -> void:
	_scene = auto_free(StoryScene.instantiate())
	_scene.lines = _lines
	_runner = scene_runner(_scene)
	await _runner.simulate_frames(2)


## L'écran sur le passage `passage_id` d'une partie neuve, joué avec ces dés.
func _open_passage(passage_id: StringName, dice: Array[int] = []) -> void:
	_start_run(passage_id, dice)
	await _open_scene()


func _start_run(passage_id: StringName, dice: Array[int] = [], rest_pending: bool = false) -> void:
	GameState.run = StoryRun.start(GameState.campaign, GameState.party_definitions())
	GameState.run.passage_id = passage_id
	GameState.run.rest_pending = rest_pending
	GameState.story_completed = false
	GameState.story_dice = FixedDice.new(dice)


func _open_scene() -> void:
	_scene = auto_free(StoryScene.instantiate())
	_runner = scene_runner(_scene)
	await _runner.simulate_frames(2)


## Saute les répliques du passage, comme Tab.
func _skip() -> void:
	_scene.skip()
	await _runner.simulate_frames(2)


func _wait_for_scene_change() -> void:
	for _frame: int in 120:
		if not SceneRouter.is_changing():
			return
		await get_tree().process_frame


func _question() -> PanelContainer:
	return _scene.get_node_or_null("Question") as PanelContainer


# --- Répliques -----------------------------------------------------------------


func test_first_line_is_typed_letter_by_letter() -> void:
	await _open_lines()
	assert_int(_scene.current_index()).is_equal(0)
	assert_bool(_scene.is_typing()).is_true()
	var text_label: Label = _scene.get_node("%TextLabel")
	assert_int(text_label.visible_characters).is_less(text_label.get_total_character_count())
	assert_str((_scene.get_node("%SpeakerLabel") as Label).text).is_equal(_lines[0].speaker)


func test_enter_shows_whole_line_then_next_line() -> void:
	await _open_lines()
	_runner.simulate_key_pressed(KEY_ENTER)
	await _runner.await_input_processed()
	assert_bool(_scene.is_typing()).is_false()
	assert_int(_scene.current_index()).is_equal(0)

	_runner.simulate_key_pressed(KEY_ENTER)
	await _runner.await_input_processed()
	assert_int(_scene.current_index()).is_equal(1)
	assert_bool(_scene.is_typing()).is_true()


func test_line_finishes_typing_by_itself() -> void:
	await _open_lines()
	# 3 s de jeu, en accéléré : assez pour écrire la première réplique.
	# Note Godot : Engine.time_scale (que règle set_time_factor) accélère le
	# temps du jeu, minuteries comprises.
	_runner.set_time_factor(9)
	await get_tree().create_timer(3.0).timeout
	assert_bool(_scene.is_typing()).is_false()


func test_lines_finished_after_the_last_line() -> void:
	await _open_lines()
	var emitted := [false]
	_scene.lines_finished.connect(func() -> void: emitted[0] = true)
	# Deux appuis par réplique : tout afficher, puis passer à la suivante.
	for i in _lines.size() * 2:
		_scene.advance()
	assert_bool(emitted[0]).is_true()
	assert_bool(_scene.is_done()).is_true()


func test_skip_finishes_the_lines() -> void:
	await _open_lines()
	var emitted := [false]
	_scene.lines_finished.connect(func() -> void: emitted[0] = true)
	_runner.simulate_key_pressed(KEY_TAB)
	await _runner.await_input_processed()
	assert_bool(emitted[0]).is_true()


func test_history_lists_lines_already_read_and_pauses_the_lines() -> void:
	await _open_lines()
	_scene.advance()
	_scene.advance()
	_runner.simulate_key_pressed(KEY_H)
	await _runner.await_input_processed()
	assert_bool(_scene.is_history_open()).is_true()
	var history: RichTextLabel = _scene.get_node("%HistoryTextLabel")
	assert_str(history.get_parsed_text()).contains(_lines[0].text)
	assert_str(history.get_parsed_text()).contains(_lines[1].text)
	# Historique ouvert : Entrée ne fait pas avancer.
	_scene.advance()
	assert_int(_scene.current_index()).is_equal(1)
	_runner.simulate_key_pressed(KEY_H)
	await _runner.await_input_processed()
	assert_bool(_scene.is_history_open()).is_false()


# --- Partie ------------------------------------------------------------------


## L'introduction finit sur l'embuscade : après ses répliques, le combat.
func test_a_passage_with_a_fight_opens_the_fight_after_its_lines() -> void:
	await _open_passage(&"intro")
	assert_array(_opened).is_empty()
	await _skip()
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.COMBAT])


## Après les répliques, les choix du passage, numérotés ; un test dit sa
## compétence et sa difficulté.
func test_the_choices_come_after_the_lines() -> void:
	await _open_passage(&"wand_found")
	assert_bool((_scene.get_node("%ChoicePanel") as Control).visible).is_false()
	await _skip()
	assert_bool((_scene.get_node("%ChoicePanel") as Control).visible).is_true()
	assert_array(Array(_scene.choice_texts())).contains_exactly(
		["Monter tout droit (1)", "Longer la crête (Discrétion, DD 12) (2)"]
	)


func test_a_plain_choice_plays_the_next_passage() -> void:
	await _open_passage(&"wand_found")
	await _skip()
	_runner.simulate_key_pressed(KEY_1)
	await _runner.await_input_processed()
	assert_str(GameState.run.passage_id).is_equal("goblin_band")
	assert_bool((_scene.get_node("%ChoicePanel") as Control).visible).is_false()
	assert_str((_scene.get_node("%TextLabel") as Label).text).is_equal(
		GameState.campaign.passage(&"goblin_band").lines[0].text
	)
	# La partie est sauvegardée au nouveau passage.
	SaveManager.reload()
	assert_str(SaveManager.data["story"]["passage"]).is_equal("goblin_band")


## Qui fouille : chacun, sa chance et l'allié qui l'aide ; le plus sûr a le
## focus. Retour revient aux choix.
func test_a_test_asks_who_tries_it_with_each_chance() -> void:
	await _open_passage(&"after_ambush")
	await _skip()
	assert_array(Array(_scene.choice_texts())).contains_exactly(["Fouiller les caisses (Perception, DD 10) (1)"])
	_scene.press_choice(0)
	var run := GameState.run
	var search := GameState.campaign.passage(&"after_ambush").choices[0]
	var expected: Array[String] = []
	for i in run.party.size():
		var helper := run.definitions[run.helper(search, i)]
		expected.append(
			"%s (%d)" % [StoryTexts.roller_option(run.definitions[i], run.success_chance(search, i), helper), i + 1]
		)
	expected.append(StoryTexts.BACK)
	assert_array(Array(_scene.choice_texts())).contains_exactly(expected)
	assert_str(_scene.choice_texts()[0]).contains("Guerrier").contains("aidé par Roublard")
	(_scene.get_node("%ChoicePanel").find_child("BackButton", true, false) as Button).pressed.emit()
	await _runner.simulate_frames(1)
	assert_array(Array(_scene.choice_texts())).contains_exactly(["Fouiller les caisses (Perception, DD 10) (1)"])


## Une longue liste de choix (les questions à Milos) s'arrête sous la barre
## du haut et défile, au lieu de recouvrir l'historique.
func test_a_long_choice_list_stays_below_the_top_bar() -> void:
	await _open_passage(&"wand_found")
	await _skip()
	_scene._clear_choices()
	for i in 12:
		_scene._add_choice_button("Question %d ?" % (i + 1), i, func() -> void: pass)
	_scene._open_choices(0)
	await _runner.simulate_frames(2)
	var panel: Control = _scene.get_node("%ChoicePanel")
	var top_bar: Control = _scene.get_node("TopBar")
	assert_float(panel.get_rect().position.y).is_greater_equal(top_bar.get_rect().end.y)
	assert_float(panel.get_rect().end.y).is_less_equal((_scene.get_node("Box") as Control).get_rect().position.y)
	var scroll: ScrollContainer = _scene.get_node("%ChoiceScroll")
	assert_int(scroll.get_v_scroll_bar().max_value as int).is_greater(int(scroll.size.y))


## Échap à « Qui s'en charge ? » revient aux choix, sans ouvrir le menu Pause.
func test_escape_leaves_who_rolls_without_pausing() -> void:
	await _open_passage(&"after_ambush")
	await _skip()
	_scene.press_choice(0)
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.await_input_processed()
	assert_array(Array(_scene.choice_texts())).contains_exactly(["Fouiller les caisses (Perception, DD 10) (1)"])
	assert_bool((_scene.get_node("PauseMenu") as CanvasLayer).visible).is_false()
	assert_bool(_scene.get_tree().paused).is_false()


## Échap ferme l'historique, sans ouvrir le menu Pause.
func test_escape_closes_the_history_without_pausing() -> void:
	await _open_lines()
	_scene.toggle_history()
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.await_input_processed()
	assert_bool(_scene.is_history_open()).is_false()
	assert_bool((_scene.get_node("PauseMenu") as CanvasLayer).visible).is_false()
	assert_bool(_scene.get_tree().paused).is_false()


## Le Roublard fouille, aidé (12 et 3) : la carte de jet montre le test
## réussi, et le passage de la baguette commence.
func test_a_test_shows_its_roll_and_plays_its_outcome() -> void:
	await _open_passage(&"after_ambush", [12, 3])
	await _skip()
	_scene.press_choice(0)
	_scene.press_choice(1)
	await _runner.simulate_frames(2)
	assert_str(GameState.run.passage_id).is_equal("wand_found")
	var card: RollCard = _scene.get_node("%RollCard")
	assert_bool(card.visible).is_true()
	assert_str(card.headline()).is_equal("Roublard : Perception")
	assert_str(card.stamp()).is_equal(RollCardTexts.SUCCESS)
	assert_str(card.detail()).contains("Aidé par Guerrier")
	assert_str((_scene.get_node("%SpeakerLabel") as Label).text).is_equal("Roublard")


## La fouille réussie trouve le registre de la caravane : le narrateur
## l'annonce, puis le document s'ouvre d'office ; les répliques et les choix
## attendent qu'on le referme (D). Le bouton Documents le rouvre.
func test_a_found_handout_opens_after_the_lines() -> void:
	await _open_passage(&"after_ambush", [12, 3])
	await _skip()
	_scene.press_choice(0)
	_scene.press_choice(1)
	await _runner.simulate_frames(2)
	assert_array(GameState.run.handouts).is_equal([&"caravan_ledger"])
	var handouts_button := _scene.get_node("%HandoutsButton") as Button
	assert_bool(handouts_button.visible).is_true()
	await _skip()
	assert_str((_scene.get_node("%TextLabel") as Label).text).is_equal("Nouveau document : Registre de la caravane.")
	assert_bool(_scene.is_handouts_open()).is_true()
	assert_array(Array(_scene.handouts_panel().titles())).is_equal(["Registre de la caravane"])
	assert_str(_scene.handouts_panel().text()).contains("maître Aldric")
	_scene.advance()
	assert_bool((_scene.get_node("%ChoicePanel") as Control).visible).is_false()
	_runner.simulate_key_pressed(KEY_D)
	await _runner.await_input_processed()
	assert_bool(_scene.is_handouts_open()).is_false()
	assert_bool((_scene.get_node("%ChoicePanel") as Control).visible).is_true()
	handouts_button.pressed.emit()
	assert_bool(_scene.is_handouts_open()).is_true()
	_runner.simulate_key_pressed(KEY_ESCAPE)
	await _runner.await_input_processed()
	assert_bool(_scene.is_handouts_open()).is_false()
	assert_bool(get_tree().paused).is_false()


## Sans document trouvé, pas de bouton Documents.
func test_no_handouts_button_before_the_first_document() -> void:
	await _open_passage(&"after_ambush")
	assert_bool((_scene.get_node("%HandoutsButton") as Button).visible).is_false()
	_scene.toggle_handouts()
	assert_bool(_scene.is_handouts_open()).is_false()


## Le Roublard tire un 1 sur ses deux dés : sa Chance de Halfelin demande
## s'il relance (réglage « me demander »). Il relance : 15, réussi.
func test_halfling_luck_is_asked_during_a_test() -> void:
	Settings.automatic_choices = false
	await _open_passage(&"after_ambush", [1, 1, 15])
	await _skip()
	_scene.press_choice(0)
	_scene.press_choice(1)
	await _runner.simulate_frames(2)
	assert_object(_question()).is_not_null()
	assert_int(GameState.run.status()).is_equal(StoryRun.Status.TESTING)
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	assert_str(GameState.run.passage_id).is_equal("wand_found")
	assert_bool(GameState.run.last_check.test.luck_used).is_true()


## Réglage « décider pour moi » : la Chance relance sans rien demander.
func test_the_setting_answers_the_test_questions() -> void:
	Settings.automatic_choices = true
	await _open_passage(&"after_ambush", [1, 1, 15])
	await _skip()
	_scene.press_choice(0)
	_scene.press_choice(1)
	await _runner.simulate_frames(2)
	assert_object(_question()).is_null()
	assert_str(GameState.run.passage_id).is_equal("wand_found")


## Un repos court en attente : une question par personnage blessé (le
## Roublard ne l'est pas), puis le narrateur raconte le repos après les
## répliques du passage.
func test_a_pending_short_rest_asks_who_spends_a_hit_die() -> void:
	_start_run(&"after_ambush", [6], true)
	GameState.party[0].hp = 3
	await _open_scene()
	assert_object(_question()).is_not_null()
	_runner.simulate_key_pressed(KEY_O)
	await _runner.simulate_frames(2)
	assert_int(GameState.run.status()).is_not_equal(StoryRun.Status.RESTING)
	# Dé de vie 6 + CON 2.
	assert_int(GameState.party[0].hp).is_equal(11)
	for i in 20:
		_scene.advance()
	_scene.toggle_history()
	var history := (_scene.get_node("%HistoryTextLabel") as RichTextLabel).get_parsed_text()
	assert_str(history).contains(GameState.campaign.passage(&"after_ambush").lines[0].text)
	assert_str(history).contains("Repos court : Guerrier panse ses plaies (dé de vie 6, +8 PV)")
	assert_str(history).contains("Repos court : Roublard n'a besoin de rien.")


## Le dernier passage lu, l'histoire est finie : retour au menu.
func test_the_last_passage_ends_the_story() -> void:
	await _open_passage(&"victory")
	await _skip()
	assert_bool(GameState.story_completed).is_true()
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.MENU])


## Le dernier passage des gobelins : leurs pièces remplissent la bourse,
## affichée en haut à gauche, et le narrateur le dit après les répliques.
func test_the_goblin_coins_fill_the_purse() -> void:
	_start_run(&"goblin_band")
	GameState.run.enter(&"victory")
	await _open_scene()
	assert_str(_scene.purse_text()).is_equal("Bourse : 20 po")
	var last := GameState.passage().lines.size()
	while _scene.current_index() < last:
		_scene.advance()
	assert_str((_scene.get_node("%TextLabel") as Label).text).is_equal("Le groupe gagne 20 po.")


## Un camp de test : repos long, 10 po trouvées ; le passeur coûte 15 po.
func _start_camp() -> void:
	var line := DialogueLine.new()
	line.speaker = Texts.NARRATOR
	line.text = "Le groupe campe au bord du fleuve."
	var camp := PassageDef.new()
	camp.id = &"camp"
	camp.lines = [line]
	for kind: StoryEffect.Kind in [StoryEffect.Kind.LONG_REST, StoryEffect.Kind.GAIN_GOLD]:
		var effect := StoryEffect.new()
		effect.kind = kind
		effect.gold = 10
		camp.effects.append(effect)
	for option: Array in [["Payer le passeur", &"ferry", 15], ["Marcher", &"road", 0]]:
		var choice := ChoiceDef.new()
		choice.text = option[0]
		choice.target = option[1]
		choice.cost = option[2]
		camp.choices.append(choice)
	var road := PassageDef.new()
	road.id = &"road"
	road.lines = [line]
	var ferry := PassageDef.new()
	ferry.id = &"ferry"
	var campaign := CampaignDef.new()
	campaign.party = GameState.campaign.party
	campaign.first_passage = &"camp"
	campaign.passages = [camp, road, ferry]
	var definitions := GameState.party_definitions()
	var party: Array[PartyMember] = []
	for definition in definitions:
		var member := PartyMember.fresh(definition)
		party.append(member)
	party[0].hp = 4
	GameState.run = StoryRun.new()
	GameState.run.campaign = campaign
	GameState.run.definitions = definitions
	GameState.run.party = party
	GameState.run.enter(&"camp")
	GameState.story_completed = false
	GameState.story_dice = FixedDice.new([] as Array[int])


## Le repos long se prend sans question et le narrateur le raconte ; le
## choix trop cher est grisé avec son prix, et ne se joue pas.
func test_a_long_rest_then_a_choice_too_dear_for_the_purse() -> void:
	_start_camp()
	await _open_scene()
	assert_object(_question()).is_null()
	assert_int(GameState.party[0].hp).is_equal(GameState.party_definitions()[0].max_hp)
	assert_str(_scene.purse_text()).is_equal("Bourse : 10 po")
	for i in 20:
		_scene.advance()
	_scene.toggle_history()
	var history := (_scene.get_node("%HistoryTextLabel") as RichTextLabel).get_parsed_text()
	assert_str(history).contains("Le groupe gagne 10 po.")
	assert_str(history).contains("Repos long : Guerrier regagne 8 PV.")
	assert_str(history).contains("Repos long : Roublard n'a besoin de rien.")
	_scene.toggle_history()
	assert_array(Array(_scene.choice_texts())).contains_exactly(["Payer le passeur (15 po) (1)", "Marcher (2)"])
	assert_bool(_scene.is_choice_disabled(0)).is_true()
	assert_bool(_scene.is_choice_disabled(1)).is_false()
	_scene.press_choice(0)
	_runner.simulate_key_pressed(KEY_1)
	await _runner.await_input_processed()
	assert_str(GameState.run.passage_id).is_equal("camp")
	_scene.press_choice(1)
	assert_str(GameState.run.passage_id).is_equal("road")


## La crête ratée (la Roublarde, aidée : 2 et 2) : l'éboulement après les
## répliques. Le Guerrier rate (3, relance de l'Inspiration 4 : 5 contre
## 12), la Roublarde réussit
## (15 + 5) ; 5 dégâts contondants pour le Guerrier, puis le combat.
func test_the_rockfall_asks_for_saving_throws_then_tells_them() -> void:
	Settings.automatic_choices = true
	await _open_passage(&"wand_found", [2, 2, 3, 4, 15, 5])
	await _skip()
	_scene.press_choice(1)
	_scene.press_choice(1)
	await _runner.simulate_frames(2)
	assert_str(GameState.run.passage_id).is_equal("ridge_seen")
	await _skip()
	assert_int(GameState.run.status()).is_equal(StoryRun.Status.FIGHTING)
	assert_int(GameState.party[0].hp).is_equal(GameState.party_definitions()[0].max_hp - 5)
	assert_str((_scene.get_node("%TextLabel") as Label).text).is_equal(
		"Guerrier : Sauvegarde de Dextérité : 5 contre DD 12, raté."
	)
	var card: RollCard = _scene.get_node("%RollCard")
	assert_str(card.headline()).is_equal("Guerrier : Sauvegarde de Dextérité")
	assert_str(card.stamp()).is_equal(RollCardTexts.FAILURE)
	for i in 10:
		_scene.advance()
	_scene.toggle_history()
	var history := (_scene.get_node("%HistoryTextLabel") as RichTextLabel).get_parsed_text()
	assert_str(history).contains("Roublard : Sauvegarde de Dextérité : 20 contre DD 12, réussi.")
	assert_str(history).contains("Guerrier prend 5 dégâts contondants (7 / 12 PV).")
	_scene.toggle_history()
	await _skip()
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.COMBAT])
