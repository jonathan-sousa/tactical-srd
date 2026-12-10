## Budget du tour d'un personnage, à lire d'un coup d'œil, sur deux lignes
## de la fiche (CharacterPanel) : les cases de l'action, de l'action bonus et
## de la réaction, chacune avec son nom, tramées une fois dépensées (les
## mêmes cases que sur les lignes du menu, voir CostBox) ; puis le
## déplacement restant, en chiffres et en jauge de cases. Une case ou le
## déplacement survolés ouvrent leur fiche du glossaire (GlossaryLayer).
##
## Note Godot : un Control qui redéfinit _draw dessine lui-même son contenu,
## comme un <canvas>. queue_redraw() demande à le redessiner.
class_name TurnBudget
extends Control

const ROW_HEIGHT := 24.0
## Le nom à côté de la case : petit, la lettre dans la case est en grand.
const NAME_FONT_SIZE := 8
const FONT_SIZE := 16
const GAUGE_HEIGHT := 8.0
const GAUGE_GAP := 2.0
## Largeur la plus petite de la jauge de déplacement.
const MIN_GAUGE_WIDTH := 48.0
## Écart entre deux cases, et entre une case et son nom.
const ITEM_GAP := 12.0
const NAME_GAP := 4.0

var action_available := true
var bonus_available := true
var reaction_available := true
var movement_left := 0
var speed := 0
## La fiche ouverte par le survol, ou vide.
var _hovered_id: StringName = &""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(_on_mouse_exited)


func set_budget(p_action: bool, p_bonus: bool, p_reaction: bool, p_movement_left: int, p_speed: int) -> void:
	action_available = p_action
	bonus_available = p_bonus
	reaction_available = p_reaction
	movement_left = p_movement_left
	speed = p_speed
	queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(0, ROW_HEIGHT * 2.0 + 4.0)


## Où sont les cases et leur nom, puis le déplacement : la zone que le
## survol de chaque coût couvre, avec ce coût.
func cost_rects() -> Dictionary[Action.Cost, Rect2]:
	var font := get_theme_font(&"font", &"Label")
	var rects: Dictionary[Action.Cost, Rect2] = {}
	var x := 0.0
	for cost: Action.Cost in [Action.Cost.ACTION, Action.Cost.BONUS_ACTION, Action.Cost.REACTION]:
		var width := (
			CostBox.SIZE.x
			+ NAME_GAP
			+ font.get_string_size(_name_of(cost), HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_FONT_SIZE).x
		)
		rects[cost] = Rect2(x, 0.0, width, ROW_HEIGHT)
		x += width + ITEM_GAP
	var movement_text := HudTexts.budget_movement(movement_left, speed)
	var movement_width := font.get_string_size(movement_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
	rects[Action.Cost.MOVEMENT] = Rect2(0.0, ROW_HEIGHT + 4.0, movement_width, ROW_HEIGHT)
	return rects


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var rects := cost_rects()
	for cost: Action.Cost in rects:
		if rects[cost].has_point(motion.position):
			_hovered_id = CostBox.GLOSSARY_IDS[cost]
			GlossaryLayer.hover(_hovered_id, 0, Rect2(global_position + rects[cost].position, rects[cost].size))
			return
	_on_mouse_exited()


func _on_mouse_exited() -> void:
	if not _hovered_id.is_empty():
		_hovered_id = &""
		GlossaryLayer.unhover()


func _draw() -> void:
	var font := get_theme_font(&"font", &"Label")
	var x := 0.0
	var available: Dictionary[Action.Cost, bool] = {
		Action.Cost.ACTION: action_available,
		Action.Cost.BONUS_ACTION: bonus_available,
		Action.Cost.REACTION: reaction_available,
	}
	for cost: Action.Cost in available:
		# Seule la case est tramée : le mot, en petit, deviendrait illisible.
		CostBox.draw_box(
			self,
			Rect2(Vector2(x, (ROW_HEIGHT - CostBox.SIZE.y) / 2.0), CostBox.SIZE),
			Texts.COST_LETTERS[cost],
			not available[cost]
		)
		x += CostBox.SIZE.x + NAME_GAP
		var label := _name_of(cost)
		var baseline := (ROW_HEIGHT + font.get_ascent(NAME_FONT_SIZE) - font.get_descent(NAME_FONT_SIZE)) / 2.0
		draw_string(font, Vector2(x, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_FONT_SIZE, Palette.INK)
		x += font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_FONT_SIZE).x + ITEM_GAP

	# Déplacement : « Déplacement 4 / 6 », puis une case de jauge par case.
	var movement_text := HudTexts.budget_movement(movement_left, speed)
	var row_y := ROW_HEIGHT + 4.0
	var baseline_2 := row_y + (ROW_HEIGHT + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	draw_string(font, Vector2(0, baseline_2), movement_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Palette.INK)
	var gauge_x := font.get_string_size(movement_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x + 8.0
	var gauge_width := maxf(MIN_GAUGE_WIDTH, size.x - gauge_x)
	var squares := maxi(speed, movement_left)
	if squares <= 0:
		return
	var cell_width := (gauge_width - GAUGE_GAP * (squares - 1)) / squares
	for i in squares:
		var rect := Rect2(
			Vector2(gauge_x + i * (cell_width + GAUGE_GAP), row_y + (ROW_HEIGHT - GAUGE_HEIGHT) / 2.0),
			Vector2(cell_width, GAUGE_HEIGHT)
		)
		if i < movement_left:
			draw_rect(rect, Palette.INK)
		else:
			draw_rect(rect, Palette.SPENT, false, 2.0)


func _name_of(cost: Action.Cost) -> String:
	var names: Dictionary[Action.Cost, String] = {
		Action.Cost.ACTION: Texts.BUDGET_ACTION,
		Action.Cost.BONUS_ACTION: Texts.BUDGET_BONUS,
		Action.Cost.REACTION: Texts.BUDGET_REACTION,
	}
	return names[cost].to_upper()
