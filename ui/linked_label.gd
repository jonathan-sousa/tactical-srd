## Texte d'un écran dont les mots du glossaire sont soulignés et s'expliquent
## au survol (voir Glossary et GlossaryLayer). Il remplace un Label : même
## couleur, même taille, hauteur ajustée au texte, retour à la ligne.
##
## Note Godot : RichTextLabel affiche du BBCode, le balisage à crochets de
## Godot (`[b]gras[/b]`, `[url=…]lien[/url]`). Un texte simple passe par
## `show_text`, qui en échappe les crochets ; un texte déjà en BBCode, par
## `show_bbcode`.
class_name LinkedLabel
extends RichTextLabel

## Taille de la police (les polices pixel ne servent qu'en 16 et en 8).
@export var font_size := 16


func _init() -> void:
	bbcode_enabled = true
	# Note Godot : `fit_content` donne au RichTextLabel la hauteur de son
	# texte, comme un Label.
	fit_content = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	# Le thème donne un cadre aux RichTextLabel (le journal) : pas ici.
	add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	set_font_size(font_size)
	GlossaryLayer.attach(self)


func set_font_size(value: int) -> void:
	font_size = value
	for style: StringName in [&"normal_font_size", &"bold_font_size"]:
		add_theme_font_size_override(style, value)


## Un texte simple, ses mots du glossaire liés.
func show_text(plain: String) -> void:
	show_bbcode(escape(plain))


## Un texte en BBCode, ses mots du glossaire liés.
func show_bbcode(bbcode: String) -> void:
	text = GlossaryLayer.glossary().link(bbcode)


## Un texte simple rendu sûr en BBCode : ses crochets sont échappés.
static func escape(plain: String) -> String:
	return plain.replace("[", "[lb]")
