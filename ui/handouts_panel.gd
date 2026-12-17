## Les aides de jeu trouvées (HandoutDef) : leurs titres à gauche, le texte
## de celle qu'on lit à droite. Ouvert par le bouton Documents du récit, ou
## par le menu pause, en combat comme dans le récit.
##
## Construit en code (pas de scène), comme ControlsPanel. Échap, D ou le
## bouton Fermer le referment (`closed`).
class_name HandoutsPanel
extends PanelContainer

signal closed

const LIST_WIDTH := 320.0
const TEXT_SIZE := Vector2(720, 480)

var _handouts: Array[HandoutDef] = []
var _list: VBoxContainer
var _text_label: RichTextLabel
var _close_button: Button


func _ready() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = Texts.HANDOUTS
	title.theme_type_variation = &"HeadingLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	box.add_child(row)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	_list.add_theme_constant_override(&"separation", 8)
	row.add_child(_list)
	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.custom_minimum_size = TEXT_SIZE
	_text_label.add_theme_font_size_override(&"normal_font_size", Settings.font_size(18, 22))
	row.add_child(_text_label)
	_close_button = Button.new()
	_close_button.text = Texts.HANDOUTS_CLOSE
	_close_button.custom_minimum_size = Vector2(0, 44)
	_close_button.pressed.connect(func() -> void: closed.emit())
	box.add_child(_close_button)


## Montre ces aides de jeu, ouvertes sur celle numéro `selected`.
func show_handouts(found: Array[HandoutDef], selected: int) -> void:
	_handouts = found
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i in found.size():
		var button := Button.new()
		button.text = found[i].title
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 44)
		var index := i
		button.pressed.connect(func() -> void: read(index))
		_list.add_child(button)
	read(selected)
	_close_button.grab_focus()


## Affiche l'aide de jeu numéro `index`.
func read(index: int) -> void:
	_text_label.clear()
	if index < 0 or index >= _handouts.size():
		return
	var handout := _handouts[index]
	_text_label.push_bold()
	_text_label.add_text(handout.title)
	_text_label.pop()
	_text_label.newline()
	_text_label.newline()
	_text_label.add_text(handout.text)


## Le texte affiché, pour les tests.
func text() -> String:
	return _text_label.get_parsed_text()


func titles() -> PackedStringArray:
	var found := PackedStringArray()
	for handout in _handouts:
		found.append(handout.title)
	return found


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key := event as InputEventKey
	var d_pressed := key != null and key.pressed and not key.echo and key.keycode == KEY_D
	if event.is_action_pressed(&"ui_cancel") or d_pressed:
		get_viewport().set_input_as_handled()
		closed.emit()
