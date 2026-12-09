## Page « Commandes » du menu Pause : les gestes et les touches du combat.
## Le rappel dans la colonne de droite ne s'affiche que pendant les premiers rounds ;
## ici, il est toujours disponible.
##
## Construit en code (pas de scène) : un titre, la liste, un bouton Retour.
## Échap revient aussi au menu Pause.
class_name ControlsPanel
extends PanelContainer

signal closed

const WIDTH := 640.0
const LIST_HEIGHT := 420.0

var _list_label: RichTextLabel
var _back_button: Button


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = Texts.CONTROLS_TITLE
	title.theme_type_variation = &"HeadingLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_list_label = RichTextLabel.new()
	_list_label.bbcode_enabled = true
	_list_label.fit_content = false
	_list_label.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	_list_label.text = Texts.controls_text()
	box.add_child(_list_label)
	_back_button = Button.new()
	_back_button.text = Texts.CHOICE_BACK
	_back_button.custom_minimum_size = Vector2(0, 44)
	_back_button.pressed.connect(func() -> void: closed.emit())
	box.add_child(_back_button)


## Le texte suit la disposition du clavier : à recalculer à chaque ouverture.
func refresh() -> void:
	_list_label.text = Texts.controls_text()
	_back_button.grab_focus()


func text() -> String:
	return _list_label.get_parsed_text()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
