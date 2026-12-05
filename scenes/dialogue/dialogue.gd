## Boîte de dialogue générique, pilotée par un DialogueDef.
##
## Texte affiché lettre par lettre ; clic ou Entrée affiche toute la
## réplique d'un coup, puis passe à la suivante. Après la dernière, émet
## `finished` et, dans l'histoire, passe à l'étape suivante.
##
## « Passer » (Tab) saute tout le dialogue ; « Historique » (H) montre les
## répliques déjà lues.
##
## Après un repos court, le joueur dit d'abord qui dépense son dé de vie
## (une question par personnage blessé), puis le narrateur raconte le repos.
class_name DialogueBox
extends Control

signal finished
## Réponse à la question du dé de vie.
signal rest_answered(spend: bool)

const CHARACTERS_PER_SECOND := 45.0

## Dialogue à jouer. Vide : on prend celui de l'étape courante de l'histoire.
@export var dialogue: DialogueDef

var _index := -1
var _shown := 0.0
var _typing := false
var _story_mode := false
var _done := false
## Mode démo : temps écoulé depuis que la réplique est entièrement affichée.
var _autoplay_wait := 0.0

@onready var _speaker_label: Label = %SpeakerLabel
@onready var _text_label: Label = %TextLabel
@onready var _portrait: TextureRect = %Portrait
@onready var _hint_label: Label = %HintLabel
@onready var _skip_button: Button = %SkipButton
@onready var _history_button: Button = %HistoryButton
@onready var _history_panel: PanelContainer = %HistoryPanel
@onready var _history_text_label: RichTextLabel = %HistoryTextLabel


func _ready() -> void:
	_hint_label.text = Texts.DIALOGUE_HINT
	AudioManager.play_music(AudioManager.MENU_MUSIC)
	_skip_button.text = Texts.DIALOGUE_SKIP
	_skip_button.shortcut = _key_shortcut(KEY_TAB)
	_skip_button.pressed.connect(skip)
	_history_button.text = Texts.DIALOGUE_HISTORY
	_history_button.shortcut = _key_shortcut(KEY_H)
	_history_button.pressed.connect(toggle_history)
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())
	if dialogue == null:
		var step := GameState.current_step()
		if step != null and step.kind == StoryStep.Kind.DIALOGUE:
			dialogue = step.dialogue
			_story_mode = true
			if GameState.pending_rest:
				await _ask_short_rest()
			dialogue = _with_rest_report(dialogue)
	if dialogue == null or dialogue.lines.is_empty():
		push_error("Dialogue : aucune réplique à afficher.")
		return
	_show_line(0)


## Repos court : pour chaque personnage blessé qui a encore un dé de vie, le
## joueur choisit de le dépenser ou non (en mode démo : oui). Puis le repos
## est pris (GameState.take_short_rest).
func _ask_short_rest() -> void:
	var definitions := GameState.party_definitions()
	var spend: Array[bool] = []
	for i in GameState.party.size():
		spend.append(false)
	for i in GameState.rest_candidates():
		if Autoplay.enabled:
			spend[i] = true
			continue
		spend[i] = await _ask_rest_question(PromptTexts.hit_die_prompt(definitions[i], GameState.party[i]))
	GameState.take_short_rest(spend)


## Panneau Oui / Non posé au-dessus du dialogue, le temps de la réponse.
func _ask_rest_question(question: String) -> bool:
	var panel := PanelContainer.new()
	panel.name = "RestQuestion"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	panel.add_child(box)
	var label := Label.new()
	label.text = question
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(520, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 16)
	box.add_child(buttons)
	for answer: bool in [true, false]:
		var button := Button.new()
		button.name = "Yes" if answer else "No"
		button.text = "%s (%s)" % [Texts.YES if answer else Texts.NO, "O" if answer else "N"]
		button.custom_minimum_size = Vector2(120, 44)
		button.shortcut = _key_shortcut(KEY_O if answer else KEY_N)
		button.pressed.connect(func() -> void: rest_answered.emit(answer))
		buttons.add_child(button)
	add_child(panel)
	# Note Godot : la taille d'un conteneur n'est connue qu'une fois rempli ;
	# on le recentre alors sur l'écran.
	panel.reset_size()
	panel.position = (size - panel.size) / 2.0
	(buttons.get_child(0) as Button).grab_focus()
	var spend: bool = await rest_answered
	panel.queue_free()
	return spend


## Après un repos court, le narrateur dit ce que chacun a récupéré, après
## les répliques du dialogue. Le dialogue d'origine n'est pas modifié.
func _with_rest_report(source: DialogueDef) -> DialogueDef:
	var report := GameState.take_rest_report()
	if report.is_empty():
		return source
	var told := source.duplicate() as DialogueDef
	told.lines = source.lines.duplicate()
	var definitions := GameState.party_definitions()
	for i in report.size():
		var narration := DialogueLine.new()
		narration.speaker = Texts.NARRATOR
		narration.text = LogTexts.short_rest_line(definitions[i].display_name, report[i])
		told.lines.append(narration)
	return told


func current_index() -> int:
	return _index


func is_typing() -> bool:
	return _typing


func _process(delta: float) -> void:
	if Autoplay.enabled and not _typing and not _done:
		_autoplay_wait += delta
		if _autoplay_wait >= Autoplay.STEP_DELAY * 2.0:
			_autoplay_wait = 0.0
			advance()
	if not _typing:
		return
	_shown += delta * CHARACTERS_PER_SECOND
	_text_label.visible_characters = int(_shown)
	if _text_label.visible_characters >= _text_label.get_total_character_count():
		_complete_line()


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	var clicked := mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


## Affiche toute la réplique si elle s'écrit encore, sinon passe à la suivante.
func advance() -> void:
	if _done or dialogue == null or _history_panel.visible:
		return
	if _typing:
		_complete_line()
	elif _index + 1 < dialogue.lines.size():
		_show_line(_index + 1)
	else:
		_finish()


## Saute le reste du dialogue.
func skip() -> void:
	if _done or dialogue == null:
		return
	_history_panel.hide()
	_finish()


## Ouvre ou ferme l'historique des répliques déjà lues.
func toggle_history() -> void:
	if dialogue == null:
		return
	if _history_panel.visible:
		_history_panel.hide()
		_history_button.text = Texts.DIALOGUE_HISTORY
		return
	_history_text_label.clear()
	for i in _index + 1:
		var line := dialogue.lines[i]
		_history_text_label.push_color(Palette.GOLD)
		_history_text_label.add_text(line.speaker)
		_history_text_label.pop()
		_history_text_label.newline()
		_history_text_label.add_text(line.text)
		_history_text_label.newline()
		_history_text_label.newline()
	_history_panel.show()
	_history_button.text = Texts.DIALOGUE_HISTORY_CLOSE


func is_history_open() -> bool:
	return _history_panel.visible


func _apply_text_size() -> void:
	_text_label.add_theme_font_size_override(&"font_size", Settings.font_size(22, 26))
	_history_text_label.add_theme_font_size_override(&"normal_font_size", Settings.font_size(18, 22))


static func _key_shortcut(key: Key) -> Shortcut:
	var event := InputEventKey.new()
	event.keycode = key
	var shortcut := Shortcut.new()
	shortcut.events = [event]
	return shortcut


func _show_line(index: int) -> void:
	_index = index
	var line := dialogue.lines[index]
	_speaker_label.text = line.speaker
	_text_label.text = line.text
	if Autoplay.enabled:
		Autoplay.report("%s : %s" % [line.speaker, line.text])
	_text_label.visible_characters = 0
	_portrait.texture = line.portrait
	_portrait.visible = line.portrait != null
	_hint_label.modulate.a = 0.0
	_shown = 0.0
	_typing = true


func _complete_line() -> void:
	_typing = false
	_text_label.visible_characters = -1
	_hint_label.modulate.a = 1.0


func _finish() -> void:
	_done = true
	finished.emit()
	if _story_mode:
		GameState.finish_step(GameState.Outcome.DONE)
