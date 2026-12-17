## Écran de défaite : réessayer le combat (repart d'un combat propre), ou
## après un danger qui a fait tomber tout le groupe, reprendre au dernier
## choix (la dernière sauvegarde) ; ou revenir au menu.
extends Control

@onready var _defeat_title_label: Label = %DefeatTitleLabel
@onready var _defeat_message_label: Label = %DefeatMessageLabel
@onready var _retry_button: Button = %RetryButton
@onready var _main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	_defeat_title_label.text = Texts.DEFEAT
	_defeat_message_label.text = GameState.campaign.defeat_message
	_main_menu_button.text = Texts.MAIN_MENU
	if GameState.run != null and GameState.run.defeat == StoryRun.Defeat.HAZARD:
		_retry_button.text = Texts.RESUME_LAST_CHOICE
		_retry_button.pressed.connect(_resume_last_save)
	else:
		# Le passage en cours est le combat perdu : le relancer repart de ses
		# données, avec les PV d'avant le combat.
		_retry_button.text = Texts.RETRY_COMBAT
		_retry_button.pressed.connect(GameState.retry_combat)
	_main_menu_button.pressed.connect(func() -> void: SceneRouter.go_to(SceneRouter.MENU))
	_retry_button.grab_focus()
	if Autoplay.enabled:
		Autoplay.later(self, func() -> void: SceneRouter.go_to(SceneRouter.MENU))


## Après un danger : reprend la dernière sauvegarde, écrite au passage
## d'avant le danger, avec les mêmes dés (refaire le même choix redonne la
## même issue). Sauvegarde illisible : le menu.
func _resume_last_save() -> void:
	if SaveManager.reload() == SaveManager.Status.OK and SaveManager.restore_into(GameState):
		GameState.go_to_current()
	else:
		SceneRouter.go_to(SceneRouter.MENU)
