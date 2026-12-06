## Une ligne de l'ordre d'initiative : qui, et avec quel jet.
class_name InitiativeEntry
extends RefCounted

var combatant: Combatant
## Jet complet, avec ses deux dés en cas d'avantage ou de désavantage.
var roll: D20Roll
var bonus: int
## Rang échangé par Alert : le jet et le bonus sont ceux de l'autre.
var swapped: bool = false


func _init(p_combatant: Combatant, p_roll: D20Roll, p_bonus: int) -> void:
	combatant = p_combatant
	roll = p_roll
	bonus = p_bonus


## Total de l'initiative : le dé retenu plus le bonus.
func total() -> int:
	return roll.natural + bonus
