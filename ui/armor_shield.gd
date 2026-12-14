## Classe d'armure d'un combattant, dans un bouclier plein : bulle au survol
## et fiche des combattants. Dans la fiche, le survol du bouclier ouvre la
## définition de la CA (GlossaryLayer).
##
## Note Godot : `_draw` dessine un Control avec des primitives (polygone,
## texte), comme un canvas HTML ; `queue_redraw` le fait redessiner.
class_name ArmorShield
extends Control

## Hauteur du bouclier dans la bulle au survol et dans la fiche.
const SMALL := 44.0
const LARGE := 56.0

var armor_class := 10:
	set(value):
		armor_class = value
		queue_redraw()


func _init(height := SMALL, explains := false) -> void:
	custom_minimum_size = Vector2(roundf(height * 0.85), height)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS if explains else Control.MOUSE_FILTER_IGNORE
	if explains:
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var outline := PackedVector2Array(
		[Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.55), Vector2(w / 2.0, h), Vector2(0, h * 0.55)]
	)
	draw_colored_polygon(outline, Palette.INK)
	var font_size := 24 if h >= LARGE else 16
	var text := str(armor_class)
	var width := Fonts.TEXT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(roundf((w - width) / 2.0), roundf(h * 0.42 + font_size * 0.35))
	draw_string(Fonts.TEXT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.PAPER)


func _on_mouse_entered() -> void:
	GlossaryLayer.hover(&"armor_class", 0, get_global_rect())


func _on_mouse_exited() -> void:
	GlossaryLayer.unhover()
