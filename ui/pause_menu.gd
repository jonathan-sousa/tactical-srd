## Menu pause (Échap), utilisable dans le dialogue comme en combat.
##
## Note Godot : `get_tree().paused = true` fige tous les nodes en mode
## « pausable » (le défaut) : timers, tweens, _process et entrées. Ce menu
## est en `process_mode = ALWAYS` pour continuer à répondre pendant la pause.
class_name PauseMenu
extends CanvasLayer

## Bouton et page « Commandes », créés au lancement (lecture seule, pour les
## tests).
var controls_button: Button:
	get:
		return _controls_button
var controls_panel: ControlsPanel:
	get:
		return _controls_panel

var _controls_button: Button
var _controls_center: CenterContainer
var _controls_panel: ControlsPanel

@onready var _pause_title_label: Label = %PauseTitleLabel
@onready var _resume_button: Button = %ResumeButton
@onready var _pause_options_button: Button = %PauseOptionsButton
@onready var _back_to_menu_button: Button = %BackToMenuButton
@onready var _panel: PanelContainer = %Panel
@onready var _options_center: CenterContainer = %OptionsCenter
@onready var _pause_options_panel: OptionsPanel = %PauseOptionsPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_pause_title_label.text = Texts.PAUSE
	_resume_button.text = Texts.RESUME
	_pause_options_button.text = Texts.OPTIONS
	_back_to_menu_button.text = Texts.BACK_TO_MENU
	_resume_button.pressed.connect(close)
	_pause_options_button.pressed.connect(_on_options_pressed)
	_back_to_menu_button.pressed.connect(_on_menu_pressed)
	_pause_options_panel.closed.connect(_on_options_closed)
	# Page « Commandes » : un bouton après Options, et sa page, centrée.
	_controls_button = Button.new()
	_controls_button.text = Texts.CONTROLS
	_controls_button.custom_minimum_size = Vector2(0, 44)
	_pause_options_button.add_sibling(_controls_button)
	_controls_button.pressed.connect(_on_controls_pressed)
	_controls_center = CenterContainer.new()
	_controls_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_center.visible = false
	add_child(_controls_center)
	_controls_panel = ControlsPanel.new()
	_controls_center.add_child(_controls_panel)
	_controls_panel.closed.connect(_on_controls_closed)


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not SceneRouter.is_changing():
		get_viewport().set_input_as_handled()
		if visible:
			close()
		else:
			open()


func open() -> void:
	visible = true
	_panel.visible = true
	_options_center.visible = false
	_controls_center.visible = false
	get_tree().paused = true
	_resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _on_options_pressed() -> void:
	_panel.visible = false
	_options_center.visible = true
	_pause_options_panel.sync_from_settings()


## Retour des options vers les boutons de la pause (Échap y compris : le
## panneau d'options, plus profond dans l'arbre, reçoit la touche en premier).
func _on_options_closed() -> void:
	_options_center.visible = false
	_panel.visible = true
	_pause_options_button.grab_focus()


func _on_controls_pressed() -> void:
	_panel.visible = false
	_controls_center.visible = true
	_controls_panel.refresh()


func _on_controls_closed() -> void:
	_controls_center.visible = false
	_panel.visible = true
	_controls_button.grab_focus()


func is_showing_controls() -> bool:
	return _controls_center.visible


## Quitter un combat en cours le fera recommencer au prochain Continuer :
## la progression n'avance qu'à la fin d'une étape.
func _on_menu_pressed() -> void:
	SceneRouter.go_to(SceneRouter.MENU)
