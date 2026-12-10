## Bulle d'un mot du glossaire : son nom, puis sa définition, dont les mots
## du glossaire sont soulignés à leur tour. GlossaryLayer la crée, la place
## et la ferme ; elle capte la souris pour qu'on puisse en survoler les mots.
class_name GlossaryBubble
extends PanelContainer

const WIDTH := 320.0
const FONT_SIZE := 16
## Marges intérieures (style TooltipPanel : 12 px de chaque côté).
const TEXT_MARGIN := 24.0

## Le mot affiché.
var entry_id: StringName
## Sa définition, liée : GlossaryLayer y branche le survol des liens.
var body_label: RichTextLabel


func _init(entry: GlossaryEntryDef, glossary: Glossary) -> void:
	entry_id = entry.id
	theme_type_variation = &"TooltipPanel"
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 4)
	add_child(box)
	var title := make_label()
	title.text = "[b]%s[/b]" % entry.display_name
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	body_label = make_label()
	body_label.text = glossary.link(entry.description, entry.id)
	box.add_child(body_label)


## Un texte à liens, de la largeur de la bulle. Note Godot : `fit_content`
## donne au RichTextLabel la hauteur de son texte, comme un Label.
static func make_label() -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - TEXT_MARGIN, 0)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	label.add_theme_font_size_override(&"normal_font_size", FONT_SIZE)
	label.add_theme_font_size_override(&"bold_font_size", FONT_SIZE)
	return label
