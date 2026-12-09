## Case d'un coût : sa lettre (A action, B action bonus, R réaction, D
## déplacement) dans un cadre de 2 px, tramée quand ce coût est déjà dépensé
## ce tour-ci. Sur une ligne du menu de commandes ; la fiche dessine les
## mêmes cases (TurnBudget, par `draw_box`).
class_name CostBox
extends Control

const FONT_SIZE := 16
const SIZE := Vector2(20, 22)
const BORDER := 2.0

var letter := ""
var spent := false
## Couleur de la case disponible : sombre sur une ligne survolée ou choisie
## (fond clair).
var color := Palette.INK


func _init(p_letter: String = "") -> void:
	letter = p_letter
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_spent(value: bool) -> void:
	if value != spent:
		spent = value
		queue_redraw()


func _draw() -> void:
	draw_box(self, Rect2(Vector2.ZERO, SIZE), letter, spent, color)


## Dessine une case de coût dans `rect`, sur n'importe quel Control.
static func draw_box(canvas: Control, rect: Rect2, text: String, is_spent: bool, ink := Palette.INK) -> void:
	var color := Palette.SPENT if is_spent else ink
	canvas.draw_rect(rect.grow(-BORDER / 2.0), color, false, BORDER)
	var font := canvas.get_theme_font(&"font", &"Label")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	var baseline := rect.position.y + (rect.size.y + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	canvas.draw_string(
		font,
		Vector2(rect.position.x + (rect.size.x - width) / 2.0 + 1.0, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		FONT_SIZE,
		color
	)
