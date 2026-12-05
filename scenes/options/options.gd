## Écran Options ouvert depuis le menu principal.
extends Control

@onready var _options_panel: OptionsPanel = %OptionsPanel


func _ready() -> void:
	AudioManager.play_music(AudioManager.MENU_MUSIC)
	_options_panel.closed.connect(func() -> void: SceneRouter.go_to(SceneRouter.MENU))
