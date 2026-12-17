## Écran de défaite : réessayer le combat (repart d'un combat propre) ou
## revenir au menu.
extends Control

@onready var _defeat_title_label: Label = %DefeatTitleLabel
@onready var _defeat_message_label: Label = %DefeatMessageLabel
@onready var _retry_button: Button = %RetryButton
@onready var _main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	_defeat_title_label.text = Texts.DEFEAT
	_defeat_message_label.text = GameState.campaign.defeat_message
	_retry_button.text = Texts.RETRY_COMBAT
	_main_menu_button.text = Texts.MAIN_MENU
	# Le passage en cours est toujours le combat perdu : le relancer repart
	# de ses données, avec les PV d'avant le combat.
	_retry_button.pressed.connect(GameState.retry_combat)
	_main_menu_button.pressed.connect(func() -> void: SceneRouter.go_to(SceneRouter.MENU))
	_retry_button.grab_focus()
	if Autoplay.enabled:
		Autoplay.later(self, func() -> void: SceneRouter.go_to(SceneRouter.MENU))
