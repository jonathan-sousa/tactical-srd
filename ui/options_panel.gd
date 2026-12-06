## Panneau d'options réutilisable : écran Options (depuis le menu) et menu
## pause. Chaque changement est appliqué et enregistré tout de suite.
class_name OptionsPanel
extends PanelContainer

## Émis quand le joueur quitte le panneau (bouton Retour ou Échap).
signal closed

## Clé du réglage de l'Inspiration héroïque (une proposition, pas un Choice).
const INSPIRATION_KEY := "heroic_inspiration"
## Listes de la section « Choix en combat », par clé.
var _choice_pickers: Dictionary[String, OptionButton] = {}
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


## Section « Choix en combat » : une liste par choix (demander, toujours,
## jamais ; pour l'Inspiration, quand la proposer). Construite en code : les
## lignes suivent Settings.CHOICE_KEYS.
func _build_choices() -> void:
	var content := _options_back_button.get_parent()
	# Vitesse des combats, juste avant les choix en combat.
	var speed_line := HBoxContainer.new()
	speed_line.add_theme_constant_override(&"separation", 16)
	var speed_label := Label.new()
	speed_label.text = Texts.COMBAT_SPEED
	speed_label.custom_minimum_size = Vector2(230, 0)
	speed_label.tooltip_text = Texts.COMBAT_SPEED_TOOLTIP
	speed_label.mouse_filter = Control.MOUSE_FILTER_PASS
	speed_line.add_child(speed_label)
	_speed_option_button = OptionButton.new()
	_speed_option_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_option_button.tooltip_text = Texts.COMBAT_SPEED_TOOLTIP
	for speed: int in Texts.COMBAT_SPEED_NAMES:
		_speed_option_button.add_item(Texts.COMBAT_SPEED_NAMES[speed], speed)
	_speed_option_button.item_selected.connect(
		func(index: int) -> void:
			Settings.set_combat_speed(_speed_option_button.get_item_id(index) as Settings.CombatSpeed)
	)
	speed_line.add_child(_speed_option_button)
	content.add_child(speed_line)
	content.move_child(speed_line, _options_back_button.get_index())
	var header := Label.new()
	header.text = Texts.COMBAT_CHOICES
	header.theme_type_variation = &"AccentLabel"
	content.add_child(header)
	content.move_child(header, _options_back_button.get_index())
	var rows: Array = [
		[
			Settings.HALFLING_LUCK,
			[
				[Texts.CHOICE_ASK, Settings.Choice.ASK],
				[Texts.CHOICE_ALWAYS, Settings.Choice.ALWAYS],
				[Texts.CHOICE_NEVER, Settings.Choice.NEVER]
			]
		],
		[
			Settings.SAVAGE_ATTACKER,
			[[Texts.CHOICE_ASK, Settings.Choice.ASK], [Texts.CHOICE_KEEP_BEST, Settings.Choice.ALWAYS]]
		],
		[
			Settings.OPPORTUNITY_ATTACK,
			[
				[Texts.CHOICE_ASK, Settings.Choice.ASK],
				[Texts.CHOICE_ALWAYS, Settings.Choice.ALWAYS],
				[Texts.CHOICE_NEVER, Settings.Choice.NEVER]
			]
		],
		[
			INSPIRATION_KEY,
			[
				[Texts.INSPIRATION_ON_FAILURE, CombatState.InspirationOffer.ON_FAILURE],
				[Texts.INSPIRATION_ON_EVERY_DIE, CombatState.InspirationOffer.ON_EVERY_DIE],
				[Texts.CHOICE_NEVER, CombatState.InspirationOffer.NEVER]
			]
		],
	]
	for row: Array in rows:
		var key: String = row[0]
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 16)
		var label := Label.new()
		label.text = Texts.CHOICE_LABELS[key]
		label.custom_minimum_size = Vector2(230, 0)
		label.tooltip_text = Texts.CHOICE_TOOLTIPS[key]
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		line.add_child(label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.tooltip_text = Texts.CHOICE_TOOLTIPS[key]
		for option: Array in row[1]:
			picker.add_item(option[0], option[1])
		picker.item_selected.connect(_on_choice_selected.bind(key, picker))
		line.add_child(picker)
		content.add_child(line)
		content.move_child(line, _options_back_button.get_index())
		_choice_pickers[key] = picker


func _on_choice_selected(index: int, key: String, picker: OptionButton) -> void:
	var value := picker.get_item_id(index)
	if key == INSPIRATION_KEY:
		Settings.set_inspiration_offer(value as CombatState.InspirationOffer)
	else:
		Settings.set_choice(key, value as Settings.Choice)


func _sync_choices() -> void:
	_speed_option_button.select(_speed_option_button.get_item_index(int(Settings.combat_speed)))
	for key: String in _choice_pickers:
		var picker := _choice_pickers[key]
		var value := int(Settings.inspiration_offer) if key == INSPIRATION_KEY else int(Settings.choice(key))
		picker.select(picker.get_item_index(value))
