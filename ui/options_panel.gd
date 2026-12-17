## Panneau d'options réutilisable : écran Options (depuis le menu) et menu
## pause. Chaque changement est appliqué et enregistré tout de suite.
class_name OptionsPanel
extends PanelContainer

## Émis quand le joueur quitte le panneau (bouton Retour ou Échap).
signal closed

## Liste du réglage « Choix pendant les jets ».
var _choices_option_button: OptionButton
## Liste de la palette de l'écran.
var _palette_option_button: OptionButton
## Liste de la vitesse des combats.
var _speed_option_button: OptionButton

@onready var _options_title_label: Label = %OptionsTitleLabel
@onready var _volume_label: Label = %VolumeLabel
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value_label: Label = %VolumeValueLabel
@onready var _music_label: Label = %MusicLabel
@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value_label: Label = %MusicValueLabel
@onready var _sfx_label: Label = %SfxLabel
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _sfx_value_label: Label = %SfxValueLabel
@onready var _fullscreen_check_button: CheckButton = %FullscreenCheckButton
@onready var _large_text_check_button: CheckButton = %LargeTextCheckButton
@onready var _options_back_button: Button = %OptionsBackButton


func _ready() -> void:
	_options_title_label.text = Texts.OPTIONS
	_volume_label.text = Texts.MASTER_VOLUME
	_music_label.text = Texts.MUSIC_VOLUME
	_sfx_label.text = Texts.EFFECTS_VOLUME
	_fullscreen_check_button.text = Texts.FULLSCREEN
	_large_text_check_button.text = Texts.LARGE_TEXT
	_options_back_button.text = Texts.BACK
	_build_choices()
	sync_from_settings()
	_volume_slider.value_changed.connect(_on_volume_changed)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_fullscreen_check_button.toggled.connect(func(enabled: bool) -> void: Settings.set_fullscreen(enabled))
	_large_text_check_button.toggled.connect(func(enabled: bool) -> void: Settings.set_large_text(enabled))
	_options_back_button.pressed.connect(func() -> void: closed.emit())


## Affiche les valeurs actuelles et donne le focus clavier au premier réglage.
func sync_from_settings() -> void:
	# set_value_no_signal : mettre à jour l'affichage sans déclencher
	# l'enregistrement, qui n'est voulu que pour un changement du joueur.
	_volume_slider.set_value_no_signal(roundf(Settings.master_volume * 100.0))
	_music_slider.set_value_no_signal(roundf(Settings.music_volume * 100.0))
	_sfx_slider.set_value_no_signal(roundf(Settings.effects_volume * 100.0))
	_fullscreen_check_button.set_pressed_no_signal(Settings.fullscreen)
	_large_text_check_button.set_pressed_no_signal(Settings.large_text)
	_sync_choices()
	_update_volume_label()
	if is_visible_in_tree():
		_volume_slider.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_volume_changed(value: float) -> void:
	Settings.set_master_volume(value / 100.0)
	_update_volume_label()


func _on_music_changed(value: float) -> void:
	Settings.set_music_volume(value / 100.0)
	_update_volume_label()


func _on_sfx_changed(value: float) -> void:
	Settings.set_effects_volume(value / 100.0)
	_update_volume_label()
	# Un bruitage pour entendre le nouveau volume des effets.
	AudioManager.play(AudioManager.HIT)


func _update_volume_label() -> void:
	_volume_value_label.text = "%d %%" % int(_volume_slider.value)
	_music_value_label.text = "%d %%" % int(_music_slider.value)
	_sfx_value_label.text = "%d %%" % int(_sfx_slider.value)


## Vitesse des combats et choix en combat : des listes, construites en code.
func _build_choices() -> void:
	_palette_option_button = _add_picker(Texts.PALETTE, Texts.PALETTE_TOOLTIP)
	for id: StringName in Palette.SCREENS:
		_palette_option_button.add_item(Texts.PALETTE_NAMES[id])
		_palette_option_button.set_item_metadata(_palette_option_button.item_count - 1, id)
	_palette_option_button.item_selected.connect(
		func(index: int) -> void: Settings.set_palette(String(_palette_option_button.get_item_metadata(index)))
	)
	_speed_option_button = _add_picker(Texts.COMBAT_SPEED, Texts.COMBAT_SPEED_TOOLTIP)
	for speed: int in Texts.COMBAT_SPEED_NAMES:
		_speed_option_button.add_item(Texts.COMBAT_SPEED_NAMES[speed], speed)
	_speed_option_button.item_selected.connect(
		func(index: int) -> void:
			Settings.set_combat_speed(_speed_option_button.get_item_id(index) as Settings.CombatSpeed)
	)
	_choices_option_button = _add_picker(Texts.COMBAT_CHOICES, Texts.COMBAT_CHOICES_TOOLTIP)
	_choices_option_button.add_item(Texts.CHOICE_ASK, 0)
	_choices_option_button.add_item(Texts.CHOICE_AUTOMATIC, 1)
	_choices_option_button.item_selected.connect(
		func(index: int) -> void: Settings.set_automatic_choices(_choices_option_button.get_item_id(index) == 1)
	)


## Une ligne « libellé, liste » juste avant le bouton Retour.
func _add_picker(text: String, tooltip: String) -> OptionButton:
	var content := _options_back_button.get_parent()
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 16)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(230, 0)
	label.tooltip_text = tooltip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	line.add_child(label)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.tooltip_text = tooltip
	line.add_child(picker)
	content.add_child(line)
	content.move_child(line, _options_back_button.get_index())
	return picker


func _sync_choices() -> void:
	var palette_index := Palette.SCREENS.keys().find(StringName(Settings.palette))
	_palette_option_button.select(maxi(palette_index, 0))
	_speed_option_button.select(_speed_option_button.get_item_index(int(Settings.combat_speed)))
	_choices_option_button.select(_choices_option_button.get_item_index(1 if Settings.automatic_choices else 0))
