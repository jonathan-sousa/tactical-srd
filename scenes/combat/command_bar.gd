## Barre de commandes, en bas de l'écran, sur toute la largeur.
##
## De gauche à droite : le bouton Attaque (l'arme choisie ; un clic ouvre le
## volet des armes et des options à mains nues), les actions courantes, les
## actions de situation (visibles seulement quand elles servent), le bouton
## « Plus… » (volet des actions rares) et « Fin de tour ».
##
## La barre ne fait que ranger et afficher : ActionBar crée les boutons, les
## branche, et décide de leur état (grisé, visible). Elle gère aussi les
## touches : chacune déclenche son bouton même quand il est dans un volet
## fermé (mais pas une action de situation masquée).
##
## Chaque bouton d'action montre son icône au-dessus de son nom. Quand trop
## d'actions se présentent pour que les noms tiennent, toute la barre passe
## en icônes seules ; le nom reste dans la bulle du bouton.
##
## La barre sait aussi proposer les réponses d'une question à étapes sans
## couvrir le plateau (Préparer : la réponse, puis le déclencheur) : voir
## choose(). L'intitulé de la question est dans la ligne d'aide, juste
## au-dessus (ActionFlows l'y écrit).
class_name CommandBar
extends PanelContainer

## Émis quand un volet se ferme (la bulle d'un de ses boutons doit partir).
signal flyout_closed
## Réponse à la question en cours : son indice, ou -1 (retour, Échap).
signal choice_picked(index: int)

## Rang d'un bouton : toujours visible, visible quand la situation se
## présente, ou rangé dans le volet « Plus… ». ATTACK : dans le volet Attaque.
enum Tier { COMMON, SITUATIONAL, MORE, ATTACK }

## Hauteur des boutons : une icône de 32 px et une ligne de texte.
const BUTTON_HEIGHT := 68.0
## Hauteur d'une ligne de volet (icône à gauche du nom).
const FLYOUT_ROW_HEIGHT := 48.0
## Largeur d'un bouton d'action : la plus grande, et la plus petite quand
## beaucoup d'actions de situation se présentent à la fois (icône seule).
const SLOT_WIDTH := 176.0
const MIN_SLOT_WIDTH := 64.0
const ATTACK_WIDTH := 148.0
const MORE_WIDTH := 72.0
const END_TURN_WIDTH := 128.0
const FLYOUT_WIDTH := 236.0
const BADGE_FONT_SIZE := 8
const SLOT_FONT_SIZE := 16
const HEADER_FONT_SIZE := 16
## Tailles du nom d'un bouton d'action ou d'une réponse, de la plus grande :
## la police pixel n'est nette qu'en multiples de 8 (voir Fonts). Si aucun nom
## ne tient à la plus petite, tous passent en icône seule.
const LABEL_FONT_SIZES: Array[int] = [16, 8]
## Écart entre un volet et son bouton, en pixels.
const FLYOUT_GAP := 6.0
## Question : largeur du bouton de retour, et la plus grande largeur d'une
## réponse (sans icône, une réponse est une phrase).
const BACK_WIDTH := 104.0
const CHOICE_MAX_WIDTH := 320.0
## Réponses : marges plus fines que la barre, pour que les réponses de
## Préparer gardent leur nom.
const CHOICE_MARGIN := 6.0
## Touches des réponses d'une question, dans l'ordre.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

var attack_button: Button
## Rappel sur le bouton Attaque (« Assommer »), dans son coin haut-droit.
var attack_note_label: Label
var more_button: Button
## Le bouton « Fin de tour » de la scène (%EndTurnButton), placé à droite.
var end_turn_button: Button

var _row: HBoxContainer
var _common: HBoxContainer
var _situational: HBoxContainer
var _attack_flyout: PanelContainer
var _attack_list: VBoxContainer
var _more_flyout: PanelContainer
var _more_list: VBoxContainer
## Touches : un enregistrement par bouton (button, shortcut, tier), dans
## l'ordre d'ajout. La première touche qui correspond l'emporte.
var _keys: Array[Dictionary] = []
## Nom de chaque bouton de la barre (hors volets), pour le remettre quand
## la barre quitte le mode icônes seules.
var _labels: Dictionary[Button, String] = {}
var _compact := false
## Question en cours (choose()) : la rangée qui remplace la barre.
var _choice_row: HBoxContainer
var _choice_options: HBoxContainer
var _choice_back_button: Button
var _choice_labels: PackedStringArray = []
var _choosing := false


func _ready() -> void:
	# Le cadre des panneaux, avec des marges plus fines : la barre reste basse.
	var style := get_theme_stylebox(&"panel").duplicate() as StyleBox
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	add_theme_stylebox_override(&"panel", style)
	end_turn_button = %EndTurnButton
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 6)
	add_child(_row)
	attack_button = _make_toggle()
	attack_button.custom_minimum_size = Vector2(ATTACK_WIDTH, BUTTON_HEIGHT)
	_icon_above_text(attack_button)
	add_badge(attack_button, " ")
	attack_note_label = attack_button.get_node("KeyBadgeLabel")
	attack_note_label.add_theme_color_override(&"font_color", Palette.GOLD)
	attack_note_label.hide()
	_row.add_child(attack_button)
	_row.add_child(_separator())
	_common = _make_group()
	_row.add_child(_common)
	_situational = _make_group()
	_row.add_child(_situational)
	more_button = _make_toggle()
	more_button.text = Texts.MORE_ACTIONS
	more_button.custom_minimum_size = Vector2(MORE_WIDTH, BUTTON_HEIGHT)
	_row.add_child(more_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(spacer)
	end_turn_button.reparent(_row)
	end_turn_button.custom_minimum_size = Vector2(END_TURN_WIDTH, BUTTON_HEIGHT)
	end_turn_button.focus_mode = Control.FOCUS_NONE
	end_turn_button.text = Texts.END_TURN
	end_turn_button.add_theme_font_size_override(&"font_size", SLOT_FONT_SIZE)
	# Au survol, le bouton s'inverse (thème) : le texte prend la couleur du fond.
	for color_name: StringName in [&"font_color", &"font_focus_color"]:
		end_turn_button.add_theme_color_override(color_name, Palette.GOLD)
	add_badge(end_turn_button, Texts.END_TURN_KEY)

	_attack_list = VBoxContainer.new()
	_attack_flyout = _make_flyout(_attack_list)
	_more_list = VBoxContainer.new()
	_more_flyout = _make_flyout(_more_list)
	attack_button.pressed.connect(_toggle.bind(_attack_flyout, attack_button))
	more_button.pressed.connect(_toggle.bind(_more_flyout, more_button))
	_build_choice_row()
	resized.connect(fit)


## Retire tous les boutons d'action et d'arme (changement de personnage).
func clear() -> void:
	close_flyouts()
	_keys.clear()
	_labels.clear()
	for box: Container in [_common, _situational, _attack_list, _more_list]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()


## Range un bouton d'action à son rang, avec sa touche (affichée en badge).
func add_action(button: Button, tier: Tier, shortcut: Shortcut, key_label: String) -> void:
	match tier:
		Tier.COMMON:
			_common.add_child(button)
		Tier.SITUATIONAL:
			_situational.add_child(button)
		Tier.MORE:
			_prepare_flyout_button(button)
			_more_list.add_child(button)
		Tier.ATTACK:
			_prepare_flyout_button(button)
			_attack_list.add_child(button)
	if tier == Tier.COMMON or tier == Tier.SITUATIONAL:
		button.size_flags_horizontal = Control.SIZE_FILL
		button.custom_minimum_size = Vector2(MIN_SLOT_WIDTH, BUTTON_HEIGHT)
		button.add_theme_font_size_override(&"font_size", SLOT_FONT_SIZE)
		_icon_above_text(button)
		_labels[button] = button.text
	# Une action de situation reste masquée jusqu'à ce qu'ActionBar la
	# montre : toutes visibles, la barre déborderait de l'écran.
	if tier == Tier.SITUATIONAL:
		button.visible = false
	if shortcut != null:
		_keys.append({"button": button, "shortcut": shortcut, "tier": tier})
		add_badge(button, key_label)
	# Un choix dans un volet le referme.
	if tier == Tier.MORE or tier == Tier.ATTACK:
		button.pressed.connect(close_flyouts)


## Propose les réponses d'une question à la place de la barre (le plateau
## reste visible) : une par bouton, avec son icône s'il y en a une, et les
## touches 1, 2… ; `back_text` : le bouton de retour, comme Échap. Renvoie
## l'indice choisi, ou -1.
##
## Note GDScript : une fonction qui contient `await` est une coroutine ;
## l'appelant l'attend avec `await bar.choose(...)`.
func choose(labels: PackedStringArray, icons: Array[Texture2D], back_text: String) -> int:
	close_flyouts()
	_choice_back_button.text = back_text
	_choice_labels = labels
	for child in _choice_options.get_children():
		_choice_options.remove_child(child)
		child.queue_free()
	for i in labels.size():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.text = labels[i]
		button.tooltip_text = labels[i]
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_theme_font_size_override(&"font_size", SLOT_FONT_SIZE)
		button.custom_minimum_size = Vector2(MIN_SLOT_WIDTH, BUTTON_HEIGHT)
		for style_name: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
			var style := button.get_theme_stylebox(style_name).duplicate() as StyleBox
			style.content_margin_left = CHOICE_MARGIN
			style.content_margin_right = CHOICE_MARGIN
			button.add_theme_stylebox_override(style_name, style)
		if i < icons.size() and icons[i] != null:
			button.icon = icons[i]
			_icon_above_text(button)
		if i < CHOICE_KEYS.size():
			add_badge(button, OS.get_keycode_string(CHOICE_KEYS[i]))
		button.pressed.connect(choice_picked.emit.bind(i))
		_choice_options.add_child(button)
	_row.hide()
	_choice_row.show()
	_choosing = true
	_fit_choices()
	var index: int = await choice_picked
	_choosing = false
	_choice_row.hide()
	_row.show()
	return index


func is_choosing() -> bool:
	return _choosing


## Boutons de la question en cours, dans l'ordre des réponses.
func choice_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child in _choice_options.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child)
	return buttons


## Rappel sur le bouton Attaque ; vide : aucun.
func set_attack_note(text: String) -> void:
	attack_note_label.text = text
	attack_note_label.visible = not text.is_empty()


## Titre de section dans le volet Attaque (« Armes », « Mains nues »).
func add_attack_header(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	label.add_theme_font_size_override(&"font_size", HEADER_FONT_SIZE)
	_attack_list.add_child(label)


## Petite étiquette de touche, dans le coin haut-droit d'un bouton.
static func add_badge(button: Button, text: String) -> void:
	if text.is_empty():
		return
	var badge := Label.new()
	badge.text = text
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override(&"font_size", BADGE_FONT_SIZE)
	badge.add_theme_color_override(&"font_color", Palette.MUTED)
	# Note Godot : ancres à droite (1.0) et décalages négatifs : l'étiquette
	# reste collée au coin haut-droit, quelle que soit la largeur du bouton.
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = -6.0
	badge.offset_top = 1.0
	badge.name = &"KeyBadgeLabel"
	button.add_child(badge)


## Le bouton est-il dans un volet (sa bulle se place alors à côté du volet) ?
func is_in_flyout(button: Control) -> bool:
	return _attack_list.is_ancestor_of(button) or _more_list.is_ancestor_of(button)


## Cadre du volet ouvert (vide si aucun) : une bulle doit l'éviter.
func open_flyout_rect() -> Rect2:
	if _attack_flyout.visible:
		return _attack_flyout.get_global_rect()
	if _more_flyout.visible:
		return _more_flyout.get_global_rect()
	return Rect2()


## Toute la barre est-elle en icônes seules (trop d'actions pour les noms) ?
func is_compact() -> bool:
	return _compact


func is_flyout_open() -> bool:
	return _attack_flyout.visible or _more_flyout.visible


func close_flyouts() -> void:
	var was_open := is_flyout_open()
	_attack_flyout.hide()
	_more_flyout.hide()
	attack_button.set_pressed_no_signal(false)
	more_button.set_pressed_no_signal(false)
	if was_open:
		flyout_closed.emit()


## Largeur des boutons d'action : la plus grande qui laisse tout tenir sur
## une ligne. Si un nom ne tient plus, tous les noms rapetissent, puis tous
## les boutons passent en icône seule. À rappeler quand une action de
## situation apparaît ou part.
func fit() -> void:
	var slots: Array[Button] = []
	for box: Container in [_common, _situational]:
		for child in box.get_children():
			if child is Button and (child as Button).visible:
				slots.append(child)
	var separation := float(_row.get_theme_constant(&"separation"))
	var fixed := ATTACK_WIDTH + MORE_WIDTH + END_TURN_WIDTH + 2.0 + separation * 6.0
	var room := size.x - get_theme_stylebox(&"panel").get_minimum_size().x - fixed
	var width := SLOT_WIDTH
	if not slots.is_empty():
		width = clampf(floorf((room - separation * slots.size()) / slots.size()), MIN_SLOT_WIDTH, SLOT_WIDTH)
	var labels: Array[String] = []
	for slot in slots:
		slot.custom_minimum_size.x = width
		labels.append(_labels[slot])
	var font_size := _fitting_font_size(slots, labels, width)
	_compact = font_size == 0
	for slot in slots:
		slot.add_theme_font_size_override(&"font_size", maxi(font_size, LABEL_FONT_SIZES[-1]))
		slot.text = "" if _compact else _labels[slot]
		# Sans texte, l'icône se centre aussi en hauteur.
		slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if _compact else VERTICAL_ALIGNMENT_TOP


## Largeur des réponses d'une question : tout sur une ligne. Si un nom ne
## tient pas, les noms rapetissent puis toutes les réponses à icône passent
## en icône seule, comme la barre (le nom reste dans l'infobulle).
func _fit_choices() -> void:
	var buttons := choice_buttons()
	if buttons.is_empty():
		return
	var separation := float(_choice_options.get_theme_constant(&"separation"))
	var fixed := BACK_WIDTH + float(_choice_row.get_theme_constant(&"separation")) * 2.0
	var room := size.x - get_theme_stylebox(&"panel").get_minimum_size().x - fixed
	var width := clampf(
		floorf((room - separation * (buttons.size() - 1)) / buttons.size()), MIN_SLOT_WIDTH, CHOICE_MAX_WIDTH
	)
	for button in buttons:
		button.custom_minimum_size.x = width
	# Seules les réponses à icône peuvent cacher leur nom : tout ou rien,
	# pour une rangée régulière. Les autres sont des phrases, coupées en « … ».
	var with_icons: Array[Button] = []
	var labels: Array[String] = []
	for i in buttons.size():
		if buttons[i].icon != null:
			with_icons.append(buttons[i])
			labels.append(_choice_labels[i])
	var font_size := _fitting_font_size(with_icons, labels, width)
	var compact := font_size == 0
	for i in buttons.size():
		var button := buttons[i]
		button.add_theme_font_size_override(&"font_size", maxi(font_size, LABEL_FONT_SIZES[-1]))
		if button.icon != null:
			button.text = "" if compact else _choice_labels[i]
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER if compact else VERTICAL_ALIGNMENT_TOP


## La plus grande taille de LABEL_FONT_SIZES où chaque nom (`labels[i]`
## sur `buttons[i]`) tient dans `width` ; 0 si aucune.
func _fitting_font_size(buttons: Array[Button], labels: Array[String], width: float) -> int:
	for font_size: int in LABEL_FONT_SIZES:
		var fits := true
		for i in buttons.size():
			var needed := (
				(
					buttons[i]
					. get_theme_font(&"font")
					. get_string_size(labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
					. x
				)
				+ buttons[i].get_theme_stylebox(&"normal").get_minimum_size().x
			)
			if needed > width:
				fits = false
				break
		if fits:
			return font_size
	return 0


func _build_choice_row() -> void:
	_choice_row = HBoxContainer.new()
	_choice_row.add_theme_constant_override(&"separation", 10)
	_choice_row.hide()
	add_child(_choice_row)
	_choice_options = _make_group()
	_choice_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_row.add_child(_choice_options)
	_choice_back_button = Button.new()
	_choice_back_button.focus_mode = Control.FOCUS_NONE
	_choice_back_button.custom_minimum_size = Vector2(BACK_WIDTH, BUTTON_HEIGHT)
	_choice_back_button.add_theme_font_size_override(&"font_size", SLOT_FONT_SIZE)
	_choice_back_button.pressed.connect(choice_picked.emit.bind(-1))
	add_badge(_choice_back_button, Texts.ESCAPE_KEY)
	_choice_row.add_child(_choice_back_button)


## L'icône au-dessus du nom, centrée.
##
## Note Godot : un Button affiche `icon` à côté de `text` ; ces deux réglages
## le placent au-dessus, centré. Avec l'icône au-dessus, Godot compte la
## hauteur du texte deux fois dans la taille minimale du bouton : la barre
## dépasserait de l'écran. `expand_icon` sort l'icône de ce calcul (elle
## prend la place libre), et `icon_max_width` la garde à 32 px, sa taille
## nette.
static func _icon_above_text(button: Button) -> void:
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.expand_icon = true
	button.add_theme_constant_override(&"icon_max_width", Icons.SIZE)


# Note Godot : _unhandled_key_input reçoit les touches que personne n'a
# prises avant : les boutons d'une question ouverte (touches 1, 2…) passent
# donc en premier.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	# Question en cours : seules ses touches comptent.
	if _choosing:
		var key := event as InputEventKey
		if key != null:
			var index := CHOICE_KEYS.find(key.keycode)
			if index >= 0 and index < choice_buttons().size():
				get_viewport().set_input_as_handled()
				choice_picked.emit(index)
		return
	for entry in _keys:
		var shortcut: Shortcut = entry["shortcut"]
		if not shortcut.matches_event(event):
			continue
		var button: Button = entry["button"]
		if entry["tier"] == Tier.SITUATIONAL and not button.visible:
			continue
		get_viewport().set_input_as_handled()
		if not button.disabled:
			button.pressed.emit()
		return


## Volet ouvert : Échap le ferme ; un clic ailleurs aussi. Un clic sur le
## plateau ne fait alors rien d'autre (pas de déplacement par mégarde) ; un
## clic sur un autre bouton de la barre agit normalement.
func _input(event: InputEvent) -> void:
	# Question en cours : Échap revient en arrière, avant le menu Pause.
	if _choosing and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		choice_picked.emit(-1)
		return
	if not is_flyout_open():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_flyouts()
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	var at := click.position
	var open := _attack_flyout if _attack_flyout.visible else _more_flyout
	var toggle := attack_button if open == _attack_flyout else more_button
	if open.get_global_rect().has_point(at) or toggle.get_global_rect().has_point(at):
		return
	close_flyouts()
	if not get_global_rect().has_point(at):
		get_viewport().set_input_as_handled()


func _toggle(flyout: PanelContainer, toggle: Button) -> void:
	var opening := not flyout.visible
	close_flyouts()
	if not opening:
		return
	toggle.set_pressed_no_signal(true)
	flyout.show()
	_place_flyout(flyout, toggle)
	# La taille du volet n'est connue qu'une fois son contenu mis en page.
	_place_flyout.call_deferred(flyout, toggle)


func _place_flyout(flyout: PanelContainer, toggle: Button) -> void:
	flyout.reset_size()
	var screen := get_viewport_rect().size
	var x := clampf(toggle.global_position.x, 8.0, screen.x - flyout.size.x - 8.0)
	flyout.global_position = Vector2(x, toggle.global_position.y - flyout.size.y - FLYOUT_GAP)


func _make_toggle() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


static func _make_group() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func _separator() -> VSeparator:
	var line := VSeparator.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## Volet : un panneau au-dessus de son bouton, hors de la mise en page de la
## barre.
##
## Note Godot : `top_level` sort un Control de la mise en page de son parent :
## on le place librement, en coordonnées de l'écran.
func _make_flyout(list: VBoxContainer) -> PanelContainer:
	var flyout := PanelContainer.new()
	flyout.top_level = true
	flyout.custom_minimum_size = Vector2(FLYOUT_WIDTH, 0)
	flyout.hide()
	list.add_theme_constant_override(&"separation", 4)
	flyout.add_child(list)
	add_child(flyout)
	return flyout


static func _prepare_flyout_button(button: Button) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, FLYOUT_ROW_HEIGHT)
