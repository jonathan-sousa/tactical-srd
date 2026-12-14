## Barre de PV d'un combattant : un cadre de 2 px et un remplissage, de 0
## (à terre) à 1 (indemne). Pour un monstre non étudié, le remplissage suit
## son état (HealthStatus.bar_fraction), pas ses PV.
class_name HitPointsBar
extends Control

const FRAME := 2.0

var fraction := 1.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init(width := 0.0, height := 12.0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size).grow(-FRAME / 2.0), Palette.INK, false, FRAME)
	var inner := Rect2(Vector2(FRAME + 1.0, FRAME + 1.0), size - Vector2(FRAME + 1.0, FRAME + 1.0) * 2.0)
	draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * fraction), inner.size.y)), Palette.INK)


## Remplissage montré pour ce combattant : ses PV si on les connaît (`exact`),
## sinon son état.
static func fraction_of(combatant: Combatant, exact: bool) -> float:
	if exact:
		return HitPoints.fraction(combatant.hp, combatant.definition.max_hp)
	return HealthStatus.bar_fraction(HealthStatus.of_combatant(combatant))
