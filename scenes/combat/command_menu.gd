## Menu de commandes, sous la fiche, dans la colonne de gauche.
##
## La page principale range les commandes par verbe : Attaquer (l'arme
## choisie, à droite), Sorts (pour un lanceur de sorts), Capacités, Actions,
## puis Fin de tour. Chaque catégorie
## ouvre sa page à la place du menu, avec un retour en tête (Échap aussi) ;
## une catégorie sans ligne visible disparaît. Une ligne montre son icône, son
## nom, sa touche et la case de son coût (voir CostBox), tramée quand ce coût
## est dépensé.
##
## Le menu ne fait que ranger et afficher : ActionBar crée les lignes, les
## branche, et décide de leur état (grisé, visible). Il gère aussi les
## touches : chacune déclenche sa ligne même quand sa page est fermée (mais
## pas une action de situation masquée).
##
## Il sait aussi proposer les réponses d'une question à étapes sans couvrir le
## plateau (Préparer : la réponse, puis le déclencheur) : voir choose().
## L'intitulé de la question est dans la ligne d'aide, à droite du plateau
## (ActionFlows l'y écrit).
class_name CommandMenu
extends PanelContainer

## Émis quand le menu revient à sa page principale (la bulle d'une ligne
## d'une autre page doit partir).
signal page_closed
## Réponse à la question en cours : son indice, ou -1 (retour, Échap).
signal choice_picked(index: int)

## Catégorie d'une ligne : la page où elle se range.
enum Category { ATTACK, FEATURES, ACTIONS, SPELLS }

## Hauteur d'une ligne : une icône de 32 px et un cadre fin.
const ROW_HEIGHT := 36.0
const FONT_SIZE := 16
## Touche et détail à droite d'une ligne : petits.
const DETAIL_FONT_SIZE := 8
## Touches des réponses d'une question, dans l'ordre.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

## Ligne « Attaquer » de la page principale : l'icône de l'arme choisie,
## son nom à droite ; un clic ouvre la page des armes.
var attack_button: Button
var spells_button: Button
var features_button: Button
var actions_button: Button
## Le bouton « Fin de tour » de la scène (%EndTurnButton), en bas du menu.
var end_turn_button: Button

var _main: VBoxContainer
## Page de chaque catégorie, et la liste de ses lignes.
var _pages: Dictionary[Category, VBoxContainer] = {}
var _lists: Dictionary[Category, VBoxContainer] = {}
## Ligne de la page principale qui ouvre chaque catégorie.
var _openers: Dictionary[Category, Button] = {}
## Touches : un enregistrement par ligne (button, shortcut, situational),
## dans l'ordre d'ajout. La première touche qui correspond l'emporte.
var _keys: Array[Dictionary] = []
## Question en cours (choose()) : la page qui remplace le menu.
var _choice_page: VBoxContainer
var _choice_options: VBoxContainer
var _choice_back_button: Button
var _choosing := false


func _ready() -> void:
	# Le cadre des panneaux, avec des marges plus fines : le menu garde la
	# place de ses lignes.
	var style := get_theme_stylebox(&"panel").duplicate() as StyleBox
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	add_theme_stylebox_override(&"panel", style)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	end_turn_button = %EndTurnButton
	_main = _make_page()
	attack_button = _make_opener(Texts.MENU_ATTACK, Category.ATTACK)
	spells_button = _make_opener(Texts.MENU_SPELLS, Category.SPELLS)
	features_button = _make_opener(Texts.MENU_FEATURES, Category.FEATURES)
	actions_button = _make_opener(Texts.MENU_ACTIONS, Category.ACTIONS)
	var line := HSeparator.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(line)
	end_turn_button.reparent(_main)
	end_turn_button.text = Texts.END_TURN
	_style_row(end_turn_button)
	# Au survol, la ligne s'inverse (thème) : le texte prend la couleur du fond.
	for color_name: StringName in [&"font_color", &"font_focus_color"]:
		end_turn_button.add_theme_color_override(color_name, Palette.GOLD)
	_set_detail(end_turn_button, Texts.END_TURN_KEY)
	for category: Category in [Category.ATTACK, Category.SPELLS, Category.FEATURES, Category.ACTIONS]:
		var page := _make_page()
		_make_back_button(page, _openers[category].text, show_main)
		var list := VBoxContainer.new()
		list.add_theme_constant_override(&"separation", 2)
		_add_scrolled(page, list)
		page.hide()
		_pages[category] = page
		_lists[category] = list
	_choice_page = _make_page()
	_choice_back_button = _make_back_button(_choice_page, "", choice_picked.emit.bind(-1))
	_choice_options = VBoxContainer.new()
	_choice_options.add_theme_constant_override(&"separation", 2)
	_add_scrolled(_choice_page, _choice_options)
	_choice_page.hide()


## Retire toutes les lignes d'action et d'arme (changement de personnage).
func clear() -> void:
	show_main()
	_keys.clear()
	for list: VBoxContainer in _lists.values():
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()


## Range une ligne dans la page de sa catégorie, avec sa touche (affichée à
## droite). `situational` : une action de situation, que sa touche ne
## déclenche pas quand elle est masquée. Une ligne choisie ramène au menu,
## sauf une case à cocher (Assommer).
func add_action(
	button: Button, category: Category, shortcut: Shortcut, key_label: String, situational: bool = false
) -> void:
	_lists[category].add_child(button)
	_style_row(button)
	_set_detail(button, key_label)
	if shortcut != null:
		_keys.append({"button": button, "shortcut": shortcut, "situational": situational})
	if not (button.toggle_mode and button.button_group == null):
		button.pressed.connect(show_main)


## Titre de section dans une page (« Armes », « Mains nues »).
func add_header(category: Category, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"MutedLabel"
	label.add_theme_font_size_override(&"font_size", DETAIL_FONT_SIZE)
	_lists[category].add_child(label)


## La case du coût d'une ligne (sans coût, pas de case), tramée si ce coût
## est déjà dépensé ce tour-ci.
func set_cost(button: Button, cost: Action.Cost, spent: bool) -> void:
	var right := _right_box(button)
	var box := right.get_node_or_null(^"CostBox") as CostBox
	if Texts.COST_LETTERS[cost].is_empty():
		if box != null:
			box.queue_free()
		return
	if box == null:
		box = CostBox.new(cost)
		box.name = &"CostBox"
		right.add_child(box)
	box.set_cost(cost)
	box.set_spent(spent)
	_sync_row_colors(button)


## Détail de la ligne Attaquer, à droite : l'arme choisie, et « Assommer »
## quand l'option est cochée.
func set_attack_detail(text: String) -> void:
	_set_detail(attack_button, text)


## Une catégorie sans ligne visible disparaît de la page principale.
func update_categories() -> void:
	for category: Category in [Category.SPELLS, Category.FEATURES, Category.ACTIONS]:
		var any := false
		for child in _lists[category].get_children():
			if child is Button and (child as Button).visible:
				any = true
				break
		_openers[category].visible = any


## Ouvre la page d'une catégorie à la place du menu.
func open_page(category: Category) -> void:
	_main.hide()
	for each: Category in _pages:
		_pages[each].visible = each == category


## Revient à la page principale.
func show_main() -> void:
	if _choosing:
		return
	var was_open := is_page_open()
	for page: VBoxContainer in _pages.values():
		page.hide()
	_main.show()
	if was_open:
		page_closed.emit()


func is_page_open() -> bool:
	for page: VBoxContainer in _pages.values():
		if page.visible:
			return true
	return false


## La ligne est-elle rangée dans une page (et pas sur la page principale) ?
func is_in_page(button: Control) -> bool:
	for list: VBoxContainer in _lists.values():
		if list.is_ancestor_of(button):
			return true
	return false


## Propose les réponses d'une question à la place du menu (le plateau reste
## visible) : une ligne par réponse, avec son icône s'il y en a une, et les
## touches 1, 2… ; `back_text` : la ligne de retour, comme Échap. Renvoie
## l'indice choisi, ou -1.
##
## Note GDScript : une fonction qui contient `await` est une coroutine ;
## l'appelant l'attend avec `await menu.choose(...)`.
func choose(labels: PackedStringArray, icons: Array[Texture2D], back_text: String) -> int:
	show_main()
	_choice_back_button.text = Texts.MENU_BACK % back_text
	for child in _choice_options.get_children():
		_choice_options.remove_child(child)
		child.queue_free()
	for i in labels.size():
		var button := make_row()
		button.text = labels[i]
		button.tooltip_text = labels[i]
		if i < icons.size() and icons[i] != null:
			button.icon = icons[i]
		button.pressed.connect(choice_picked.emit.bind(i))
		_choice_options.add_child(button)
		_style_row(button)
		if i < CHOICE_KEYS.size():
			_set_detail(button, OS.get_keycode_string(CHOICE_KEYS[i]))
	_main.hide()
	_choice_page.show()
	_choosing = true
	var index: int = await choice_picked
	_choosing = false
	_choice_page.hide()
	_main.show()
	return index


func is_choosing() -> bool:
	return _choosing


## Lignes de la question en cours, dans l'ordre des réponses.
func choice_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child in _choice_options.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child)
	return buttons


## Une ligne du menu, à remplir (texte, icône) puis à ranger (add_action).
static func make_row() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	# Le texte ne fixe pas la largeur : trop long, il est coupé par « … ».
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


# Note Godot : _unhandled_key_input reçoit les touches que personne n'a
# prises avant : les lignes d'une question ouverte (touches 1, 2…) passent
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
		if entry["situational"] and not button.visible:
			continue
		get_viewport().set_input_as_handled()
		if not button.disabled:
			button.pressed.emit()
		return


## Échap : une question revient en arrière, une page revient au menu, avant
## le menu Pause.
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _choosing:
		get_viewport().set_input_as_handled()
		choice_picked.emit(-1)
	elif is_page_open():
		get_viewport().set_input_as_handled()
		show_main()


## Place `list` dans `page`, dans un défilement vertical qui prend la hauteur
## qui reste. Note Godot : un ScrollContainer ne demande pas la hauteur de son
## contenu ; sans lui, une longue liste (les actions du Roublard, avec Chercher
## et Ramasser) grandissait le panneau et poussait tout l'écran vers le haut
## (#183).
func _add_scrolled(page: VBoxContainer, list: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	page.add_child(scroll)


func _make_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 2)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	return page


## Ligne de la page principale qui ouvre la page d'une catégorie.
func _make_opener(text: String, category: Category) -> Button:
	var button := make_row()
	button.text = text
	button.pressed.connect(open_page.bind(category))
	_main.add_child(button)
	_style_row(button)
	if category != Category.ATTACK:
		_set_detail(button, ">")
	_openers[category] = button
	return button


## Ligne de retour en tête d'une page : « < Actions », et Échap à droite.
func _make_back_button(page: VBoxContainer, title: String, on_pressed: Callable) -> Button:
	var button := make_row()
	button.text = Texts.MENU_BACK % title
	button.pressed.connect(on_pressed)
	page.add_child(button)
	_style_row(button)
	_set_detail(button, Texts.ESCAPE_KEY)
	return button


## Cadre plus fin que celui des boutons du thème : une ligne garde la hauteur
## de son icône.
func _style_row(button: Button) -> void:
	for style_name: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
		if not button.has_theme_stylebox(style_name):
			continue
		var style := button.get_theme_stylebox(style_name).duplicate() as StyleBox
		style.content_margin_top = 2.0
		style.content_margin_bottom = 2.0
		button.add_theme_stylebox_override(style_name, style)
	# Note Godot : le signal `draw` part à chaque redessin du bouton, donc à
	# chaque changement d'état (survol, choix, grisé).
	button.draw.connect(_sync_row_colors.bind(button))


## Le détail à droite d'une ligne (sa touche, ou l'arme choisie), en petit.
func _set_detail(button: Button, text: String) -> void:
	var right := _right_box(button)
	var label := right.get_node_or_null(^"KeyBadgeLabel") as Label
	if label == null:
		label = Label.new()
		label.name = &"KeyBadgeLabel"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.add_theme_font_size_override(&"font_size", DETAIL_FONT_SIZE)
		label.add_theme_color_override(&"font_color", Palette.MUTED)
		right.add_child(label)
		right.move_child(label, 0)
	label.text = text.to_upper()
	label.visible = not text.is_empty()
	_sync_row_colors(button)


## Survolée ou choisie, une ligne s'inverse (thème) : sa touche et la case de
## son coût prennent la couleur de son texte, sombre sur fond clair.
func _sync_row_colors(button: Button) -> void:
	var inverted := not button.disabled and (button.button_pressed or button.is_hovered())
	var ink := button.get_theme_color(&"font_hover_color") if inverted else Palette.INK
	var right := _right_box(button)
	var label := right.get_node_or_null(^"KeyBadgeLabel") as Label
	if label != null:
		label.add_theme_color_override(&"font_color", ink if inverted else Palette.MUTED)
	var box := right.get_node_or_null(^"CostBox") as CostBox
	if box != null and box.color != ink:
		box.color = ink
		box.queue_redraw()


## Boîte à droite d'une ligne, qui porte le détail et la case du coût.
##
## Note Godot : ancrée au bord droit, sur toute la hauteur de la ligne ; elle
## grandit vers la gauche avec son contenu.
static func _right_box(button: Button) -> HBoxContainer:
	var right := button.get_node_or_null(^"Right") as HBoxContainer
	if right != null:
		return right
	right = HBoxContainer.new()
	right.name = &"Right"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override(&"separation", 6)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_bottom = 1.0
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -6.0
	right.alignment = BoxContainer.ALIGNMENT_END
	button.add_child(right)
	right.resized.connect(_reserve_right.bind(button, right))
	return right


## Le texte d'une ligne alignée à gauche s'arrête avant la boîte de droite :
## un nom trop long est coupé par « … » au lieu de passer sous la touche.
##
## Note Godot : `content_margin_right` est la marge intérieure droite du
## cadre du bouton (StyleBox) ; le texte ne la franchit pas.
static func _reserve_right(button: Button, right: HBoxContainer) -> void:
	if button.alignment != HORIZONTAL_ALIGNMENT_LEFT:
		return
	for style_name: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
		if button.has_theme_stylebox_override(style_name):
			button.get_theme_stylebox(style_name).content_margin_right = right.size.x - right.offset_right + 4.0
