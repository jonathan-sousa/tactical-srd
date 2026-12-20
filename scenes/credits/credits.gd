## Écran Crédits : attribution du SRD 5.2.1, mentions des campagnes (source,
## licence), licence de Godot Engine et de ses composants tiers, outils
## utilisés.
##
## Les licences de Godot sont lues à l'exécution (`Engine.get_*`) : elles
## restent exactes à chaque mise à jour du moteur, sans copie à maintenir.
extends Control

const HEADING_COLOR := Palette.GOLD
const MUTED_COLOR := Palette.MUTED

@onready var _credits_title_label: Label = %CreditsTitleLabel
@onready var _credits_body_label: RichTextLabel = %CreditsBodyLabel
@onready var _credits_back_button: Button = %CreditsBackButton


func _ready() -> void:
	_credits_title_label.text = Texts.CREDITS
	AudioManager.play_music(AudioManager.MENU_MUSIC)
	_credits_back_button.text = Texts.BACK
	_credits_back_button.pressed.connect(_back)
	_fill()
	_credits_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	SceneRouter.go_to(SceneRouter.MENU)


func _fill() -> void:
	_credits_body_label.clear()
	_heading(str(ProjectSettings.get_setting("application/config/name")))

	_heading(Texts.CREDITS_RULES)
	_paragraph(Texts.SRD_ATTRIBUTION)

	# Les mentions d'une campagne sont des données de son CampaignDef.
	for campaign in GameState.registry.campaigns:
		if not campaign.credits.is_empty():
			_heading(campaign.title)
			_paragraph(campaign.credits)

	_heading(Texts.CREDITS_ENGINE)
	_paragraph("Godot Engine %s — https://godotengine.org" % Engine.get_version_info()["string"])
	_paragraph(Engine.get_license_text(), MUTED_COLOR)

	_heading(Texts.CREDITS_ASSETS)
	for line in Texts.CREDITS_ASSETS_LINES:
		_paragraph(line)

	_heading(Texts.CREDITS_TOOLS)
	_paragraph(Texts.CREDITS_TOOLS_BODY)

	_heading(Texts.CREDITS_THIRD_PARTY)
	for component: Dictionary in Engine.get_copyright_info():
		var lines: PackedStringArray = [component["name"]]
		for part: Dictionary in component["parts"]:
			for copyright: String in part["copyright"]:
				lines.append("© " + copyright)
			lines.append(Texts.license_line(str(part["license"])))
		_paragraph("\n".join(lines), MUTED_COLOR)

	_heading(Texts.CREDITS_LICENSES)
	# Textes des licences des polices, livrés avec le jeu (voir export_presets.cfg).
	for font_license: Array in Texts.CREDITS_FONT_LICENSES:
		_subheading(font_license[0])
		_paragraph(FileAccess.get_file_as_string(font_license[1]), MUTED_COLOR)
	# Licence du contenu d'une campagne (l'OGL 1.0a de Freeport), livrée
	# avec le jeu comme celles des polices.
	for campaign in GameState.registry.campaigns:
		if not campaign.license_file.is_empty():
			_subheading(campaign.title)
			_paragraph(FileAccess.get_file_as_string(campaign.license_file), MUTED_COLOR)
	var licenses: Dictionary = Engine.get_license_info()
	for name: String in licenses:
		_subheading(name)
		_paragraph(licenses[name], MUTED_COLOR)
	_credits_body_label.scroll_to_line(0)


func _heading(text: String) -> void:
	_credits_body_label.push_font_size(26)
	_credits_body_label.push_color(HEADING_COLOR)
	_credits_body_label.add_text(text)
	_credits_body_label.pop()
	_credits_body_label.pop()
	_credits_body_label.add_text("\n\n")


func _subheading(text: String) -> void:
	_credits_body_label.push_color(HEADING_COLOR)
	_credits_body_label.add_text(text)
	_credits_body_label.pop()
	_credits_body_label.add_text("\n")


func _paragraph(text: String, color: Color = Color(0.92, 0.9, 0.86)) -> void:
	_credits_body_label.push_color(color)
	# add_text n'interprète pas le BBCode : les textes de licence s'affichent
	# tels quels, crochets compris.
	_credits_body_label.add_text(text)
	_credits_body_label.pop()
	_credits_body_label.add_text("\n\n")
