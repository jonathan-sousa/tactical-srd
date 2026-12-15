## Tests de fumée des écrans : chargement sans erreur et état initial.
extends GdUnitTestSuite

const DialogueScene := preload("res://scenes/dialogue/dialogue.tscn")

const TestFiles := preload("res://tests/helpers/test_files.gd")
## Sauvegarde de référence de la 1.8.0 (voir tests/fixtures/saves/README.md) :
## à l'étape de la bande, un combat.
const SAVE_1_8_0 := "res://tests/fixtures/saves/save-v6-1.8.0.json"

var _save_path := TestFiles.user_path("menu_save.json")
var _settings_path := TestFiles.user_path("menu_settings.cfg")
var _real_save_path: String
var _real_settings_path: String
## Partie en mémoire avant le test : « Continuer » et « Nouvelle partie » la
## remplacent.
var _saved_step: StringName
var _saved_party: Array[PartyMember]
var _saved_completed: bool
var _saved_rest: bool
var _saved_known: Array[StringName]
## Scènes que SceneRouter aurait ouvertes (voir _record_scene_changes).
var _opened: Array[String] = []


func test_title_shows_game_name_and_prompt() -> void:
	var runner := scene_runner("res://scenes/title/title.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	assert_str((scene.get_node("%TitleLabel") as Label).text).is_equal("Projet Phénix")
	assert_str((scene.get_node("%PressKeyLabel") as Label).text).is_equal(Texts.PRESS_ANY_KEY)


# Les singletons pointent vers des fichiers de test pendant ces tests, pour
# ne jamais lire ni écraser la vraie sauvegarde ou les vraies options.
func before_test() -> void:
	_real_save_path = SaveManager.path
	_real_settings_path = Settings.path
	SaveManager.path = _save_path
	Settings.path = _settings_path
	_remove_test_files()
	SaveManager.reload()
	_saved_step = GameState.current_step_id
	_saved_party = GameState.party.duplicate()
	_saved_completed = GameState.story_completed
	_saved_rest = GameState.pending_rest
	_saved_known = GameState.known_monsters.duplicate()


func after_test() -> void:
	SceneRouter.on_open = Callable()
	SceneRouter.fade_duration = SceneRouter.FADE_DURATION
	_opened.clear()
	GameState.current_step_id = _saved_step
	GameState.party = _saved_party
	GameState.story_completed = _saved_completed
	GameState.pending_rest = _saved_rest
	GameState.known_monsters = _saved_known
	_remove_test_files()
	SaveManager.path = _real_save_path
	Settings.path = _real_settings_path
	SaveManager.reload()
	# Les vraies options, et les volumes et l'image qui vont avec.
	Settings.load_settings()
	Settings.apply()


func _remove_test_files() -> void:
	for file: String in [_save_path, _settings_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _write_save(text: String) -> void:
	var file := FileAccess.open(_save_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	SaveManager.reload()


## Le menu change de scène par SceneRouter, dont le vrai changement
## remplacerait le lanceur des tests : SceneRouter note la scène demandée au
## lieu de l'ouvrir, avec des fondus courts.
func _record_scene_changes() -> void:
	SceneRouter.fade_duration = 0.01
	SceneRouter.on_open = func(scene_path: String) -> void: _opened.append(scene_path)


## Attend la fin du changement de scène en cours.
func _wait_for_scene_change() -> void:
	for _frame: int in 120:
		if not SceneRouter.is_changing():
			return
		await get_tree().process_frame


func test_menu_disables_continue_without_game() -> void:
	assert_bool(GameState.has_game()).is_false()
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	var continue_button: Button = scene.get_node("%ContinueButton")
	assert_bool(continue_button.disabled).is_true()
	assert_str(continue_button.tooltip_text).is_equal(Texts.NO_SAVE)
	assert_bool((scene.get_node("%NewGameButton") as Button).has_focus()).is_true()


func test_defeat_screen_offers_retry_and_menu() -> void:
	var runner := scene_runner("res://scenes/defeat/defeat.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	assert_str((scene.get_node("%RetryButton") as Button).text).is_equal(Texts.RETRY_COMBAT)
	assert_str((scene.get_node("%MainMenuButton") as Button).text).is_equal(Texts.MAIN_MENU)
	# Le message nomme les personnages et le lieu : il vient de l'histoire.
	assert_str(GameState.story.defeat_message).is_not_empty()
	assert_str((scene.get_node("%DefeatMessageLabel") as Label).text).is_equal(GameState.story.defeat_message)


func test_escape_opens_and_closes_pause() -> void:
	var dialogue: DialogueBox = auto_free(DialogueScene.instantiate())
	dialogue.dialogue = DataRegistry.load_from().dialogue(&"intro")
	var runner := scene_runner(dialogue)
	await runner.simulate_frames(2)
	var pause: PauseMenu = dialogue.get_node("PauseMenu")

	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	assert_bool(pause.visible).is_true()
	assert_bool(dialogue.get_tree().paused).is_true()

	pause.close()
	assert_bool(pause.visible).is_false()
	assert_bool(dialogue.get_tree().paused).is_false()


func test_menu_enables_continue_with_a_valid_save() -> void:
	_write_save('{"version": 1, "story_step": "goblin_ambush", "player": {"def_id": "fighter_lvl1", "hp_current": 9}}')
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	var continue_button: Button = runner.scene().get_node("%ContinueButton")
	assert_bool(continue_button.disabled).is_false()
	assert_bool(continue_button.has_focus()).is_true()


func test_menu_explains_a_corrupted_save() -> void:
	_write_save("{ cassé")
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	assert_bool((scene.get_node("%ContinueButton") as Button).disabled).is_true()
	assert_str((scene.get_node("%MessageLabel") as Label).text).is_equal(Texts.SAVE_CORRUPT)


func test_menu_explains_an_unknown_version() -> void:
	_write_save('{"version": 42, "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": 12}}')
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	assert_str((runner.scene().get_node("%MessageLabel") as Label).text).is_equal(Texts.SAVE_UNKNOWN_VERSION)


func test_options_screen_changes_and_saves_volume() -> void:
	var runner := scene_runner("res://scenes/options/options.tscn")
	await runner.simulate_frames(2)
	var slider: HSlider = runner.scene().get_node("%OptionsPanel/%VolumeSlider")
	assert_bool(slider.has_focus()).is_true()
	slider.value = 40
	assert_float(Settings.master_volume).is_equal_approx(0.4, 0.001)
	assert_bool(FileAccess.file_exists(_settings_path)).is_true()


## Un seul réglage pour les choix en combat : changé dans la page des
## options, enregistré aussitôt.
func test_options_screen_sets_combat_choices() -> void:
	var runner := scene_runner("res://scenes/options/options.tscn")
	await runner.simulate_frames(2)
	var panel: Node = runner.scene().get_node("%OptionsPanel")
	var pickers := panel.find_children("*", "OptionButton", true, false)
	var choices := pickers[pickers.size() - 1] as OptionButton
	assert_int(choices.item_count).is_equal(2)
	assert_str(choices.get_item_text(choices.selected)).is_equal(Texts.CHOICE_ASK)
	choices.select(1)
	choices.item_selected.emit(1)
	assert_bool(Settings.automatic_choices).is_true()
	var config := ConfigFile.new()
	config.load(_settings_path)
	assert_bool(config.get_value("choices", "automatic")).is_true()


## La palette se choisit dans la page des options et s'applique aussitôt.
func test_options_screen_sets_the_palette() -> void:
	var runner := scene_runner("res://scenes/options/options.tscn")
	await runner.simulate_frames(2)
	var panel: Node = runner.scene().get_node("%OptionsPanel")
	var palettes := panel.find_children("*", "OptionButton", true, false)[0] as OptionButton
	assert_int(palettes.item_count).is_equal(Palette.SCREENS.size())
	assert_str(palettes.get_item_text(palettes.selected)).is_equal(Texts.PALETTE_NAMES[&"cream"])
	var paper := Palette.SCREENS.keys().find(&"paper")
	palettes.select(paper)
	palettes.item_selected.emit(paper)
	assert_str(Settings.palette).is_equal("paper")
	assert_array(ScreenFilter.colors()).is_equal(Palette.screen("paper"))
	var config := ConfigFile.new()
	config.load(_settings_path)
	assert_str(config.get_value("display", "palette")).is_equal("paper")


func test_pause_menu_opens_options_and_escape_comes_back() -> void:
	var dialogue: DialogueBox = auto_free(DialogueScene.instantiate())
	dialogue.dialogue = DataRegistry.load_from().dialogue(&"intro")
	var runner := scene_runner(dialogue)
	await runner.simulate_frames(2)
	var pause: PauseMenu = dialogue.get_node("PauseMenu")
	pause.open()
	(pause.get_node("%PauseOptionsButton") as Button).pressed.emit()
	var options_center: Control = pause.get_node("%OptionsCenter")
	assert_bool(options_center.visible).is_true()

	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	# Échap ferme les options mais laisse la pause ouverte.
	assert_bool(options_center.visible).is_false()
	assert_bool(pause.visible).is_true()
	pause.close()


func test_pause_menu_lists_the_controls() -> void:
	var dialogue: DialogueBox = auto_free(DialogueScene.instantiate())
	dialogue.dialogue = DataRegistry.load_from().dialogue(&"intro")
	var runner := scene_runner(dialogue)
	await runner.simulate_frames(2)
	var pause: PauseMenu = dialogue.get_node("PauseMenu")
	pause.open()
	pause.controls_button.pressed.emit()
	assert_bool(pause.is_showing_controls()).is_true()
	var page: ControlsPanel = pause.controls_panel
	# Les gestes qui ne sont plus rappelés sous le plateau après les premiers
	# rounds, et les touches fixes.
	assert_str(page.text()).contains("Clic droit").contains("Alt maintenu").contains("9 Préparer").contains("Espace")
	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	assert_bool(pause.is_showing_controls()).is_false()
	assert_bool(pause.visible).is_true()
	pause.close()


func test_credits_show_srd_attribution_verbatim_and_godot_license() -> void:
	var runner := scene_runner("res://scenes/credits/credits.tscn")
	await runner.simulate_frames(2)
	var text := (runner.scene().get_node("%CreditsBodyLabel") as RichTextLabel).get_parsed_text()
	assert_str(text).contains(Texts.SRD_ATTRIBUTION)
	assert_str(text).contains("https://www.dndbeyond.com/srd")
	assert_str(text).contains(Engine.get_license_text())
	assert_str(text).contains("FreeType")


func test_srd_attribution_matches_readme() -> void:
	# La mention doit être identique dans le jeu et dans le README.
	var readme := FileAccess.get_file_as_string("res://README.md")
	assert_str(readme).contains(Texts.SRD_ATTRIBUTION)


func test_menu_enables_options_and_credits() -> void:
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	assert_bool((runner.scene().get_node("%OptionsButton") as Button).disabled).is_false()
	assert_bool((runner.scene().get_node("%CreditsButton") as Button).disabled).is_false()


func test_continue_restores_the_saved_game_and_opens_its_step() -> void:
	_write_save(FileAccess.get_file_as_string(SAVE_1_8_0))
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	assert_bool(GameState.has_game()).is_false()
	_record_scene_changes()
	(runner.scene().get_node("%ContinueButton") as Button).pressed.emit()
	# La partie de la sauvegarde : l'étape de la bande, un combat, avec le
	# groupe tel qu'il était (le Roublard garde la baguette et ses charges).
	assert_str(GameState.current_step_id).is_equal("goblin_band")
	assert_int(GameState.current_step().kind).is_equal(StoryStep.Kind.ENCOUNTER)
	assert_int(GameState.party.size()).is_equal(2)
	assert_str(GameState.party[1].id).is_equal("rogue_lvl1")
	assert_int(GameState.party[1].item_charges.get(&"wand_of_magic_missiles", 0)).is_equal(7)
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.COMBAT])


## Une sauvegarde lisible dont l'étape n'existe plus : « Continuer » se
## grise et explique, le focus revient à « Nouvelle partie », rien ne change.
func test_continue_with_a_save_the_game_no_longer_knows_explains_it() -> void:
	_write_save(FileAccess.get_file_as_string(SAVE_1_8_0).replace('"goblin_band"', '"vanished_step"'))
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	var scene := runner.scene()
	var continue_button: Button = scene.get_node("%ContinueButton")
	assert_bool(continue_button.disabled).is_false()
	_record_scene_changes()
	continue_button.pressed.emit()
	assert_bool(GameState.has_game()).is_false()
	await _wait_for_scene_change()
	assert_array(_opened).is_empty()
	assert_bool(continue_button.disabled).is_true()
	assert_str((scene.get_node("%MessageLabel") as Label).text).is_equal(Texts.SAVE_CORRUPT)
	assert_bool((scene.get_node("%NewGameButton") as Button).has_focus()).is_true()


func test_new_game_without_a_save_starts_at_the_first_step() -> void:
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	_record_scene_changes()
	(runner.scene().get_node("%NewGameButton") as Button).pressed.emit()
	# Pas de confirmation : rien à écraser. La partie commence au début.
	assert_bool((runner.scene().get_node("%ConfirmDialog") as ConfirmationDialog).visible).is_false()
	assert_str(GameState.current_step_id).is_equal(GameState.story.first_step)
	assert_int(GameState.party.size()).is_equal(GameState.party_definitions().size())
	# La première étape (« intro ») est un dialogue.
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.DIALOGUE])


func test_new_game_over_a_save_asks_before_starting() -> void:
	_write_save(FileAccess.get_file_as_string(SAVE_1_8_0))
	var runner := scene_runner("res://scenes/menu/menu.tscn")
	await runner.simulate_frames(2)
	_record_scene_changes()
	(runner.scene().get_node("%NewGameButton") as Button).pressed.emit()
	var confirm: ConfirmationDialog = runner.scene().get_node("%ConfirmDialog")
	assert_bool(confirm.visible).is_true()
	assert_object(confirm.theme).is_same(ScreenFilter.window_theme)
	assert_bool(GameState.has_game()).is_false()
	await _wait_for_scene_change()
	assert_array(_opened).is_empty()
	confirm.confirmed.emit()
	assert_str(GameState.current_step_id).is_equal(GameState.story.first_step)
	await _wait_for_scene_change()
	assert_array(_opened).contains_exactly([SceneRouter.DIALOGUE])
