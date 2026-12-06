## Écran de défaite : réessayer le combat (repart d'un combat propre) ou
## revenir au menu.
extends Control

@onready var _defeat_title_label: Label = %DefeatTitleLabel
@onready var _defeat_message_label: Label = %DefeatMessageLabel
@onready var _retry_button: Button = %RetryButton
@onready var _main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	_defeat_title_label.text = Texts.DEFEAT
	_defeat_message_label.text = GameState.story.defeat_message
	_retry_button.text = Texts.RETRY_COMBAT
	_main_menu_button.text = Texts.MAIN_MENU
	# L'étape courante est toujours le combat perdu : y retourner le relance
	# depuis ses données, avec les PV d'avant le combat.
	_retry_button.pressed.connect(func() -> void: GameState.go_to_current_step())
	_main_menu_button.pressed.connect(func() -> void: SceneRouter.go_to(SceneRouter.MENU))
	_retry_button.grab_focus()
	if Autoplay.enabled:
		Autoplay.later(self, func() -> void: SceneRouter.go_to(SceneRouter.MENU))
