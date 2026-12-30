## Écran du récit, façon livre-jeu : joue le passage en cours de la partie
## (GameState.run, voir StoryRun).
##
## 1. Un repos en attente : le repos long se prend seul ; au repos court,
##    le joueur dit d'abord qui dépense son dé de vie (une question par
##    personnage blessé).
## 2. Les répliques du passage, écrites lettre par lettre ; clic ou Entrée
##    affiche toute la réplique, puis passe à la suivante. Le narrateur dit
##    ensuite ce que le groupe a gagné ou payé, et ce que chacun a récupéré
##    au repos.
## 3. Un danger du passage : chaque personnage exposé lance son jet de
##    sauvegarde (ses questions se posent comme pour un test), puis le
##    narrateur dit l'issue de chaque jet, qui s'affiche sur la carte de
##    jet, et les dégâts. Si tout le groupe tombe : l'écran de défaite.
## 4. Selon le passage : ses choix (touches 1 à 9), son combat, ou la fin de
##    l'histoire. Un choix trop cher pour la bourse est grisé, avec son
##    prix. Un choix qui demande un test fait d'abord choisir qui le
##    tente, avec la chance de chacun ; le jet s'affiche sur la carte de jet
##    et ses questions (Chance, Inspiration) se posent comme en combat, sauf
##    si le réglage « Choix pendant les jets » décide pour le joueur.
##
## « Passer » (Tab) saute les répliques du passage ; « Historique » (H)
## montre les répliques déjà lues sur cet écran ; « Documents » (D), dès le
## premier trouvé, rouvre les aides de jeu. Une aide de jeu trouvée est
## annoncée par le narrateur, puis s'ouvre d'office. La bourse du groupe
## s'affiche en haut à gauche dès qu'elle contient des pièces.
##
## La scène ne calcule aucune règle : elle demande à GameState, qui joue la
## partie.
class_name StoryScreen
extends Control

## Toutes les répliques du passage ont été lues.
signal lines_finished
## Réponse à une question Oui / Non (dé de vie, Chance, Inspiration).
signal question_answered(accepted: bool)

const CHARACTERS_PER_SECOND := 45.0
## Écart entre les choix et la boîte des répliques, en pixels.
const CHOICES_MARGIN := 16.0
## Touches des choix : 1 pour le premier, etc.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

## Répliques à jouer hors d'une partie (tests de la scène). Vide : le
## passage en cours de la partie.
@export var lines: Array[DialogueLine] = []

var _playing: Array[DialogueLine] = []
## Répliques lues sur cet écran, pour l'historique.
var _read: Array[DialogueLine] = []
## La carte de jet à montrer avec une réplique du narrateur (l'issue d'un
## jet de sauvegarde).
var _cards: Dictionary[DialogueLine, RollCardContent] = {}
var _handouts_center: CenterContainer
var _handouts_panel: HandoutsPanel
var _index := -1
var _shown := 0.0
var _typing := false
var _done := true
## Mode démo : temps écoulé depuis que la réplique est entièrement affichée.
var _autoplay_wait := 0.0

@onready var _speaker_label: Label = %SpeakerLabel
@onready var _text_label: Label = %TextLabel
@onready var _portrait: TextureRect = %Portrait
@onready var _hint_label: Label = %HintLabel
@onready var _skip_button: Button = %SkipButton
@onready var _history_button: Button = %HistoryButton
@onready var _handouts_button: Button = %HandoutsButton
@onready var _history_panel: PanelContainer = %HistoryPanel
@onready var _history_text_label: RichTextLabel = %HistoryTextLabel
@onready var _choice_panel: PanelContainer = %ChoicePanel
@onready var _choice_scroll: ScrollContainer = %ChoiceScroll
@onready var _choice_list: VBoxContainer = %ChoiceList
@onready var _roll_card: RollCard = %RollCard
@onready var _box: PanelContainer = $Box
@onready var _top_bar: HBoxContainer = $TopBar
@onready var _purse_panel: PanelContainer = %PursePanel
@onready var _purse_label: Label = %PurseLabel


func _ready() -> void:
	_hint_label.text = StoryTexts.HINT
	AudioManager.play_music(AudioManager.MENU_MUSIC)
	_skip_button.text = StoryTexts.SKIP
	_skip_button.shortcut = KeyMap.shortcut(KEY_TAB)
	_skip_button.pressed.connect(skip)
	_history_button.text = StoryTexts.HISTORY
	_history_button.shortcut = KeyMap.shortcut(KEY_H)
	_history_button.pressed.connect(toggle_history)
	_handouts_button.text = Texts.HANDOUTS_BUTTON
	_handouts_button.shortcut = KeyMap.shortcut(KEY_D)
	_handouts_button.pressed.connect(toggle_handouts)
	_handouts_center = CenterContainer.new()
	_handouts_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_handouts_center.hide()
	# Ajouté en dernier : il reçoit Échap avant le menu pause (les entrées
	# vont d'abord au dernier enfant), qui reste au-dessus (CanvasLayer).
	add_child(_handouts_center)
	_handouts_panel = HandoutsPanel.new()
	_handouts_center.add_child(_handouts_panel)
	_handouts_panel.closed.connect(_close_handouts)
	_choice_panel.hide()
	_purse_panel.hide()
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())
	if not lines.is_empty():
		_play_lines(lines)
	elif GameState.has_game():
		_play_passage()
	else:
		push_error("Récit : aucune partie en cours.")


## Joue le passage en cours : le repos en attente, les répliques, puis la
## suite (choix, combat ou fin).
func _play_passage() -> void:
	_show_purse()
	_handouts_button.visible = not GameState.run.handouts.is_empty()
	var told: Array[DialogueLine] = GameState.passage().lines.duplicate()
	var found: HandoutDef = null
	for effect in GameState.passage().effects:
		var gold_line := StoryTexts.gold_line(effect)
		if not gold_line.is_empty():
			told.append(_narration(gold_line))
		var level_line := StoryTexts.level_up_line(effect)
		if not level_line.is_empty():
			told.append(_narration(level_line))
		if effect.kind == StoryEffect.Kind.GIVE_HANDOUT:
			told.append(_narration(StoryTexts.handout_found_line(effect.handout)))
			found = effect.handout
	if GameState.run.long_rest_pending:
		var results := GameState.take_long_rest()
		var definitions := GameState.party_definitions()
		for i in results.size():
			told.append(_narration(LogTexts.long_rest_line(definitions[i].display_name, results[i])))
	if GameState.run.rest_pending:
		told.append_array(_rest_report(await _ask_short_rest()))
	if not told.is_empty():
		_play_lines(told)
		await lines_finished
	if found != null and GameState.run.handouts.has(found.id) and not Autoplay.enabled:
		open_handouts(GameState.run.handouts.find(found.id))
		await _handouts_panel.closed
	_after_lines()


func _after_lines() -> void:
	match GameState.run.status():
		StoryRun.Status.SAVING:
			_face_hazards()
		StoryRun.Status.DEFEATED:
			GameState.go_to_current()
		StoryRun.Status.FIGHTING:
			SceneRouter.go_to(SceneRouter.COMBAT)
		StoryRun.Status.ENDED:
			GameState.finish_story()
		StoryRun.Status.CHOOSING:
			_show_choices()


# --- Répliques -----------------------------------------------------------------


func _play_lines(to_play: Array[DialogueLine]) -> void:
	_playing = to_play
	_done = false
	_show_line(0)


func current_index() -> int:
	return _index


func is_typing() -> bool:
	return _typing


## Les répliques du passage sont-elles toutes lues ?
func is_done() -> bool:
	return _done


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


## Échap : « Qui s'en charge ? » revient aux choix, l'historique se ferme,
## avant le menu Pause. Note Godot : _input passe avant le menu Pause, qui
## écoute _unhandled_input ; le bouton Retour retiré de l'écran par son propre
## raccourci ne pouvait plus marquer la touche comme traitée.
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _choice_list.has_node(^"BackButton"):
		get_viewport().set_input_as_handled()
		_show_choices()
	elif _history_panel.visible:
		get_viewport().set_input_as_handled()
		toggle_history()


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	var clicked := mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		if _done:
			return
		get_viewport().set_input_as_handled()
		advance()


## Affiche toute la réplique si elle s'écrit encore, sinon passe à la suivante.
func advance() -> void:
	if _done or _history_panel.visible or _handouts_center.visible:
		return
	if _typing:
		_complete_line()
	elif _index + 1 < _playing.size():
		_show_line(_index + 1)
	else:
		_finish_lines()


## Saute les répliques restantes du passage : la dernière reste affichée,
## au-dessus des choix.
func skip() -> void:
	if _done:
		return
	_history_panel.hide()
	_history_button.text = StoryTexts.HISTORY
	if _index + 1 < _playing.size():
		_show_line(_playing.size() - 1)
	_complete_line()
	_finish_lines()


## Ouvre ou ferme les aides de jeu trouvées, sur la dernière.
func toggle_handouts() -> void:
	if _handouts_center.visible:
		_handouts_panel.closed.emit()
	elif not GameState.run.handouts.is_empty():
		open_handouts(GameState.run.handouts.size() - 1)


## Ouvre les aides de jeu trouvées sur celle numéro `index`.
func open_handouts(index: int) -> void:
	_history_panel.hide()
	_history_button.text = StoryTexts.HISTORY
	_handouts_button.visible = true
	_handouts_panel.show_handouts(GameState.campaign.handouts_of(GameState.run.handouts), index)
	_handouts_center.show()


func is_handouts_open() -> bool:
	return _handouts_center.visible


## Le panneau des aides de jeu, pour les tests.
func handouts_panel() -> HandoutsPanel:
	return _handouts_panel


func _close_handouts() -> void:
	_handouts_center.hide()


## Ouvre ou ferme l'historique des répliques déjà lues.
func toggle_history() -> void:
	if _handouts_center.visible:
		_handouts_panel.closed.emit()
	if _history_panel.visible:
		_history_panel.hide()
		_history_button.text = StoryTexts.HISTORY
		return
	_history_text_label.clear()
	for line in _read:
		_history_text_label.push_color(Palette.GOLD)
		_history_text_label.add_text(line.speaker)
		_history_text_label.pop()
		_history_text_label.newline()
		_history_text_label.add_text(line.text)
		_history_text_label.newline()
		_history_text_label.newline()
	_history_panel.show()
	_history_button.text = StoryTexts.HISTORY_CLOSE


func is_history_open() -> bool:
	return _history_panel.visible


func _apply_text_size() -> void:
	# Le récit est en Pixel Operator (StoryLabel, ui/theme.tres), dessinée à
	# 16 : agrandie ×2, ou ×3 en texte agrandi.
	_text_label.add_theme_font_size_override(&"font_size", Settings.font_size(32, 48))
	_history_text_label.add_theme_font_size_override(&"normal_font_size", Settings.font_size(18, 22))


func _show_line(index: int) -> void:
	_index = index
	var line := _playing[index]
	_read.append(line)
	_speaker_label.text = line.speaker
	_text_label.text = line.text
	if Autoplay.enabled:
		Autoplay.report("%s : %s" % [line.speaker, line.text])
	_text_label.visible_characters = 0
	_portrait.texture = Art.texture(line.portrait)
	_portrait.visible = line.portrait != null
	if _cards.has(line):
		_roll_card.show_roll(_cards[line])
	_hint_label.modulate.a = 0.0
	_shown = 0.0
	_typing = true


func _complete_line() -> void:
	_typing = false
	_text_label.visible_characters = -1
	_hint_label.modulate.a = 1.0


func _finish_lines() -> void:
	_done = true
	_hint_label.modulate.a = 0.0
	lines_finished.emit()


# --- Choix -------------------------------------------------------------------


## Les choix du passage, un bouton chacun.
func _show_choices() -> void:
	var run := GameState.run
	var choices := run.choices()
	_clear_choices()
	var first := -1
	for i in choices.size():
		var choice := choices[i]
		var button := _add_choice_button(StoryTexts.choice_label(choice), i, func() -> void: _on_choice_pressed(choice))
		button.disabled = not run.can_afford(choice)
		if first < 0 and not button.disabled:
			first = i
	_open_choices(maxi(first, 0))
	var demo := Autoplay.story_choice(run) if Autoplay.enabled else null
	if demo != null:
		Autoplay.later(self, func() -> void: _on_choice_pressed(demo))


## Le texte des boutons proposés (choix, ou qui tente le test).
func choice_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for child in _choice_list.get_children():
		var button := child as Button
		if button != null and not button.is_queued_for_deletion():
			texts.append(button.text)
	return texts


## Appuie sur le bouton numéro `index` (compté à partir de 0), comme le
## joueur, sans effet s'il est grisé : pour les tests.
func press_choice(index: int) -> void:
	var buttons: Array[Button] = []
	for child in _choice_list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	if not buttons[index].disabled:
		buttons[index].pressed.emit()


func _on_choice_pressed(choice: ChoiceDef) -> void:
	if Autoplay.enabled:
		Autoplay.report(DemoTexts.story_choice(choice))
	if not choice.has_test():
		_close_choices()
		_roll_card.hide()
		GameState.choose(choice, 0)
		_play_passage()
		return
	if Autoplay.enabled:
		_on_roller_chosen(choice, GameState.run.best_roller(choice))
		return
	_show_rollers(choice)


## Qui tente le test : chaque personnage, sa chance de réussir et l'allié
## qui l'aide. Le plus sûr a le focus.
func _show_rollers(choice: ChoiceDef) -> void:
	var run := GameState.run
	_clear_choices()
	var question := Label.new()
	question.text = StoryTexts.WHO_ROLLS
	question.theme_type_variation = &"AccentLabel"
	_choice_list.add_child(question)
	for i in run.party.size():
		var helper := run.helper(choice, i)
		var option := StoryTexts.roller_option(
			run.definitions[i], run.success_chance(choice, i), run.definitions[helper] if helper >= 0 else null
		)
		var roller := i
		_add_choice_button(option, i, func() -> void: _on_roller_chosen(choice, roller))
	var back := Button.new()
	back.name = "BackButton"
	back.text = StoryTexts.BACK
	back.shortcut = KeyMap.shortcut(KEY_ESCAPE)
	back.pressed.connect(_show_choices)
	_choice_list.add_child(back)
	_open_choices(run.best_roller(choice))


func _on_roller_chosen(choice: ChoiceDef, roller: int) -> void:
	_close_choices()
	var run := GameState.run
	var helper := run.helper(choice, roller)
	var helper_definition := run.definitions[helper] if helper >= 0 else null
	GameState.choose(choice, roller)
	while run.status() == StoryRun.Status.TESTING:
		var check := run.check
		_roll_card.show_roll(RollCardTexts.story_check(check, helper_definition))
		var accepted := check.automatic_answer()
		if not Settings.automatic_choices and not Autoplay.enabled:
			accepted = await _ask_question(StoryTexts.check_prompt(check))
		GameState.answer(accepted)
	_roll_card.show_roll(RollCardTexts.story_check(run.last_check, helper_definition))
	if Autoplay.enabled:
		Autoplay.report(DemoTexts.story_check(run.last_check))
	_play_passage()


## Les dangers du passage : chaque jet de sauvegarde, avec ses questions,
## puis le récit de leur issue, et la suite du passage.
func _face_hazards() -> void:
	var run := GameState.run
	var results: Array[HazardResult] = []
	while run.status() == StoryRun.Status.SAVING:
		var before := run.last_hazard
		GameState.save_against_hazard()
		while run.status() == StoryRun.Status.TESTING:
			var check := run.check
			_roll_card.show_roll(RollCardTexts.story_check(check, null))
			var accepted := check.automatic_answer()
			if not Settings.automatic_choices and not Autoplay.enabled:
				accepted = await _ask_question(StoryTexts.check_prompt(check))
			GameState.answer(accepted)
		if Autoplay.enabled:
			Autoplay.report(DemoTexts.story_check(run.last_check))
		if run.last_hazard != before:
			results.append(run.last_hazard)
	var told: Array[DialogueLine] = []
	for result in results:
		told.append_array(_hazard_report(result))
	_play_lines(told)
	await lines_finished
	_after_lines()


## Le narrateur raconte un danger : le jet de chacun (sur la carte de jet),
## les dégâts de ceux qui l'ont raté, ceux qui sont tombés.
func _hazard_report(result: HazardResult) -> Array[DialogueLine]:
	var told: Array[DialogueLine] = []
	for check in result.saves:
		var line := _narration(StoryTexts.save_line(check))
		_cards[line] = RollCardTexts.story_check(check, null)
		told.append(line)
	for check in result.saves:
		if check.is_success() or result.damage <= 0:
			continue
		var fell := result.fallen.has(check.member.id)
		told.append(
			_narration(
				StoryTexts.hazard_damage_line(check.definition, result.effect, result.damage, check.member.hp, fell)
			)
		)
		if fell:
			told.append(_narration(StoryTexts.fallen_line(check.definition)))
	return told


func _add_choice_button(text: String, index: int, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = PromptTexts.choice_option(text, index + 1) if index < CHOICE_KEYS.size() else text
	if index < CHOICE_KEYS.size():
		button.shortcut = KeyMap.shortcut(CHOICE_KEYS[index])
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(on_pressed)
	_choice_list.add_child(button)
	return button


func _clear_choices() -> void:
	for child in _choice_list.get_children():
		_choice_list.remove_child(child)
		child.queue_free()


## Montre les boutons, centrés au-dessus de la boîte des répliques, et
## donne le focus clavier au numéro `focused`. Une longue liste s'arrête sous
## la barre du haut et défile.
func _open_choices(focused: int) -> void:
	_choice_panel.show()
	# Note Godot : un ScrollContainer ne demande pas la hauteur de son contenu ;
	# on la lui donne, bornée à la place entre la barre du haut et la boîte.
	var room := (
		_box.position.y
		- _top_bar.get_rect().end.y
		- CHOICES_MARGIN * 2.0
		- _choice_panel.get_theme_stylebox(&"panel").get_minimum_size().y
	)
	_choice_scroll.custom_minimum_size.y = minf(_choice_list.get_combined_minimum_size().y, room)
	# Note Godot : la taille d'un conteneur n'est connue qu'une fois rempli ;
	# reset_size() la ramène à celle de son contenu.
	_choice_panel.reset_size()
	_choice_panel.position = Vector2(
		(size.x - _choice_panel.size.x) / 2.0, _box.position.y - _choice_panel.size.y - CHOICES_MARGIN
	)
	var buttons: Array[Button] = []
	for child in _choice_list.get_children():
		if child is Button:
			buttons.append(child as Button)
	if focused < buttons.size():
		buttons[focused].grab_focus()


func _close_choices() -> void:
	_clear_choices()
	_choice_panel.hide()


# --- Questions -----------------------------------------------------------------


## Repos court : pour chaque personnage blessé qui a encore un dé de vie, le
## joueur choisit de le dépenser ou non (en mode démo : oui). Puis le repos
## est pris ; rend ce que chacun a récupéré.
func _ask_short_rest() -> Array[ShortRestResult]:
	var definitions := GameState.party_definitions()
	var spend: Array[bool] = []
	for i in GameState.party.size():
		spend.append(false)
	for i in GameState.rest_candidates():
		if Autoplay.enabled:
			spend[i] = true
			continue
		spend[i] = await _ask_question(PromptTexts.hit_die_prompt(definitions[i], GameState.party[i]))
	return GameState.take_short_rest(spend)


## Après un repos court, le narrateur dit ce que chacun a récupéré.
func _rest_report(report: Array[ShortRestResult]) -> Array[DialogueLine]:
	var told: Array[DialogueLine] = []
	var definitions := GameState.party_definitions()
	for i in report.size():
		told.append(_narration(LogTexts.short_rest_line(definitions[i].display_name, report[i])))
	return told


func _narration(text: String) -> DialogueLine:
	var narration := DialogueLine.new()
	narration.speaker = Texts.NARRATOR
	narration.text = text
	return narration


## La bourse, en haut à gauche, dès qu'elle contient des pièces.
func _show_purse() -> void:
	var gold := GameState.run.gold
	_purse_label.text = StoryTexts.purse(gold)
	_purse_panel.visible = gold > 0


## Le texte de la bourse, vide quand elle est cachée : pour les tests.
func purse_text() -> String:
	return _purse_label.text if _purse_panel.visible else ""


## Le bouton numéro `index` est-il grisé ? Pour les tests.
func is_choice_disabled(index: int) -> bool:
	var buttons: Array[Button] = []
	for child in _choice_list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	return buttons[index].disabled


## Panneau Oui / Non posé au-dessus du récit, le temps de la réponse.
func _ask_question(question: String) -> bool:
	var panel := PanelContainer.new()
	panel.name = "Question"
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
		button.name = "YesButton" if answer else "NoButton"
		button.text = PromptTexts.answer_label(answer)
		button.custom_minimum_size = Vector2(120, 44)
		button.shortcut = KeyMap.shortcut(KEY_O if answer else KEY_N)
		button.pressed.connect(func() -> void: question_answered.emit(answer))
		buttons.add_child(button)
	add_child(panel)
	panel.reset_size()
	panel.position = (size - panel.size) / 2.0
	(buttons.get_child(0) as Button).grab_focus()
	var accepted: bool = await question_answered
	panel.queue_free()
	return accepted
