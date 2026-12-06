## Boîte de dialogue : texte lettre par lettre, Entrée pour tout afficher
## puis passer à la réplique suivante, signal `finished` à la fin.
extends GdUnitTestSuite

const DialogueScene := preload("res://scenes/dialogue/dialogue.tscn")
const TestFiles := preload("res://tests/helpers/test_files.gd")

## Le repos sauvegarde la partie : jamais dans la vraie sauvegarde.
var _save_path := TestFiles.user_path("dialogue_rest_save.json")
var _runner: GdUnitSceneRunner
var _scene: DialogueBox
var _dialogue: DialogueDef
var _saved_step: StringName
var _saved_party: Array[PartyMember]
var _saved_pending: bool
var _real_save_path: String


func before_test() -> void:
	# Ce que les tests de l'histoire changent dans les autoloads, remis en
	# place par after_test même si un test échoue en route.
	_saved_step = GameState.current_step_id
	_saved_party = GameState.party
	_saved_pending = GameState.pending_rest
	_real_save_path = SaveManager.path
	SaveManager.path = _save_path
	_dialogue = DataRegistry.load_from().dialogue(&"intro")
	_scene = auto_free(DialogueScene.instantiate())
	_scene.dialogue = _dialogue
	_runner = scene_runner(_scene)
	await _runner.simulate_frames(2)


func after_test() -> void:
	GameState.current_step_id = _saved_step
	GameState.party = _saved_party
	GameState.pending_rest = _saved_pending
	GameState.rest_dice = null
	GameState.rest_report.clear()
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)
	SaveManager.path = _real_save_path
	SaveManager.reload()


func test_first_line_is_typed_letter_by_letter() -> void:
	assert_int(_scene.current_index()).is_equal(0)
	assert_bool(_scene.is_typing()).is_true()
	var text_label: Label = _scene.get_node("%TextLabel")
	assert_int(text_label.visible_characters).is_less(text_label.get_total_character_count())
	assert_str((_scene.get_node("%SpeakerLabel") as Label).text).is_equal(_dialogue.lines[0].speaker)


func test_enter_shows_whole_line_then_next_line() -> void:
	_runner.simulate_key_pressed(KEY_ENTER)
	await _runner.await_input_processed()
	assert_bool(_scene.is_typing()).is_false()
	assert_int(_scene.current_index()).is_equal(0)

	_runner.simulate_key_pressed(KEY_ENTER)
	await _runner.await_input_processed()
	assert_int(_scene.current_index()).is_equal(1)
	assert_bool(_scene.is_typing()).is_true()


func test_line_finishes_typing_by_itself() -> void:
	# 3 s de jeu, en accéléré : assez pour écrire la première réplique.
	# Note Godot : Engine.time_scale (que règle set_time_factor) accélère le
	# temps du jeu, minuteries comprises.
	_runner.set_time_factor(9)
	await get_tree().create_timer(3.0).timeout
	assert_bool(_scene.is_typing()).is_false()


func test_finished_after_last_line() -> void:
	var emitted := [false]
	_scene.connect("finished", func() -> void: emitted[0] = true)
	# Deux appuis par réplique : tout afficher, puis passer à la suivante.
	for i in _dialogue.lines.size() * 2:
		_scene.advance()
	assert_bool(emitted[0]).is_true()


func test_skip_finishes_the_whole_dialogue() -> void:
	var emitted := [false]
	_scene.connect("finished", func() -> void: emitted[0] = true)
	_runner.simulate_key_pressed(KEY_TAB)
	await _runner.await_input_processed()
	assert_bool(emitted[0]).is_true()


func test_history_lists_lines_already_read_and_pauses_the_dialogue() -> void:
	_scene.advance()
	_scene.advance()
	_runner.simulate_key_pressed(KEY_H)
	await _runner.await_input_processed()
	assert_bool(_scene.is_history_open()).is_true()
	var history: RichTextLabel = _scene.get_node("%HistoryTextLabel")
	assert_str(history.get_parsed_text()).contains(_dialogue.lines[0].text)
	assert_str(history.get_parsed_text()).contains(_dialogue.lines[1].text)
	# Historique ouvert : Entrée ne fait pas avancer le dialogue.
	_scene.advance()
	assert_int(_scene.current_index()).is_equal(1)
	_runner.simulate_key_pressed(KEY_H)
	await _runner.await_input_processed()
	assert_bool(_scene.is_history_open()).is_false()


func test_after_a_short_rest_the_narrator_tells_what_each_one_recovered() -> void:
	GameState.current_step_id = &"after_ambush"
	var healed := ShortRestResult.new()
	healed.hit_die_roll = 6
	healed.healed = 8
	healed.regained.append(load("res://data/features/second_wind.tres") as Feature)
	var report: Array[ShortRestResult] = [healed, ShortRestResult.new()]
	GameState.rest_report = report
	var story_scene: DialogueBox = auto_free(DialogueScene.instantiate())
	scene_runner(story_scene)
	var told: DialogueDef = story_scene.dialogue
	var written := DataRegistry.load_from().dialogue(&"after_ambush")
	assert_int(told.lines.size()).is_equal(written.lines.size() + 2)
	assert_str(told.lines[-2].text).is_equal(
		"Repos court : Guerrier panse ses plaies (dé de vie 6, +8 PV) et retrouve une utilisation de Second souffle."
	)
	assert_str(told.lines[-1].text).is_equal("Repos court : Roublard n'a besoin de rien.")
	# Le dialogue de l'histoire n'est pas modifié, et le compte rendu est lu.
	assert_int(written.lines.size()).is_equal(5)
	assert_array(GameState.rest_report).is_empty()


func test_a_pending_short_rest_asks_who_spends_a_hit_die() -> void:
	GameState.current_step_id = &"after_ambush"
	var definitions := GameState.party_definitions()
	var wounded := PartyMember.fresh(definitions[0])
	wounded.hp = 3
	var party: Array[PartyMember] = [wounded, PartyMember.fresh(definitions[1])]
	GameState.party = party
	GameState.pending_rest = true
	GameState.rest_dice = Dice.seeded(1)
	var story_scene: DialogueBox = auto_free(DialogueScene.instantiate())
	var runner := scene_runner(story_scene)
	await runner.simulate_frames(2)
	# Une seule question : le Roublard n'est pas blessé.
	var question := story_scene.get_node("RestQuestion") as PanelContainer
	assert_object(question).is_not_null()
	runner.simulate_key_pressed(KEY_N)
	await runner.simulate_frames(2)
	assert_bool(GameState.pending_rest).is_false()
	assert_int(GameState.party[0].hp).is_equal(3)
	assert_int(GameState.party[0].hit_dice).is_equal(1)
	var told: DialogueDef = story_scene.dialogue
	assert_str(told.lines[-2].text).contains("Guerrier")
