## Bandeau « Dernier jet », au-dessus du journal : le dernier jet de dés du
## combat (attaque, sauvegarde, Discrétion, jet contre la mort…), en plus gros
## que dans le journal, sur deux lignes : ce qui s'est passé, puis le détail
## des dés.
##
## Sa couleur se lit du côté du joueur : vert si le jet l'arrange, rouge
## sinon, or pour un coup critique en sa faveur. Il s'éclaire un instant à
## chaque nouveau jet. Le texte vient des phrases du journal (Texts) : rien
## n'est recalculé ici.
class_name LastRollPanel
extends PanelContainer

enum Mood { GOOD, BAD, CRITICAL }

const MOOD_COLORS: Dictionary[Mood, Color] = {
	Mood.GOOD: Palette.HEAL,
	Mood.BAD: Palette.DANGER,
	Mood.CRITICAL: Palette.GOLD,
}
const FLASH_TINT := Color(1.5, 1.5, 1.5)
const FLASH_DURATION := 0.5

var mood := Mood.GOOD
var _title: Label
var _headline: Label
var _detail: Label
var _frame: StyleBoxFlat
var _flash: Tween


func _ready() -> void:
	_frame = StyleBoxFlat.new()
	_frame.bg_color = Color(0.1, 0.08, 0.07)
	_frame.set_corner_radius_all(4)
	_frame.border_width_left = 4
	_frame.content_margin_left = 12.0
	_frame.content_margin_right = 8.0
	_frame.content_margin_top = 6.0
	_frame.content_margin_bottom = 6.0
	add_theme_stylebox_override(&"panel", _frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	_title = Label.new()
	_title.text = Texts.LAST_ROLL_TITLE
	box.add_child(_title)
	_headline = Label.new()
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.add_theme_color_override(&"font_color", Palette.TEXT)
	box.add_child(_headline)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_color_override(&"font_color", Palette.MUTED)
	box.add_child(_detail)
	# Aucun jet encore : le bandeau attend le premier.
	hide()
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())


## Affiche un jet. `detail` : le détail des dés, ou vide s'il est déjà dans
## la phrase.
func show_roll(headline: String, detail: String, roll_mood: Mood) -> void:
	mood = roll_mood
	_headline.text = headline
	_detail.text = detail
	_detail.visible = not detail.is_empty()
	var color := MOOD_COLORS[roll_mood]
	_frame.border_color = color
	_title.add_theme_color_override(&"font_color", color)
	show()
	if _flash != null:
		_flash.kill()
	modulate = FLASH_TINT
	_flash = create_tween()
	_flash.tween_property(self, "modulate", Color.WHITE, FLASH_DURATION)


## Le jet arrange-t-il le joueur ? Vert, rouge, ou or pour un critique.
static func mood_of(good_for_player: bool, critical: bool = false) -> Mood:
	if not good_for_player:
		return Mood.BAD
	return Mood.CRITICAL if critical else Mood.GOOD


func headline() -> String:
	return _headline.text


func detail() -> String:
	return _detail.text


func _apply_text_size() -> void:
	_title.add_theme_font_size_override(&"font_size", Settings.font_size(13, 16))
	_headline.add_theme_font_size_override(&"font_size", Settings.font_size(17, 21))
	_detail.add_theme_font_size_override(&"font_size", Settings.font_size(14, 17))
