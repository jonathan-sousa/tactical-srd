## Sauvegarde de Constitution pour garder sa Concentration après des dégâts.
class_name ConcentrationSaveEvent
extends CombatEvent

var combatant: Combatant
var d20: int
var bonus: int
var total: int
var dc: int
var success: bool
## Un 1 a été relancé grâce à la Chance du Halfelin (`d20` est le nouveau jet).
var lucky: bool = false


func _init(p_combatant: Combatant, p_d20: int, p_bonus: int, p_dc: int, p_success: bool) -> void:
	combatant = p_combatant
	d20 = p_d20
	bonus = p_bonus
	total = p_d20 + p_bonus
	dc = p_dc
	success = p_success
