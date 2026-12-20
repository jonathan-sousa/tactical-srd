## Assez d'ennemis sont hors de combat : ceux qui tenaient encore debout
## s'enfuient et quittent le plateau (`EncounterDef.flee_threshold`).
class_name EnemiesFledEvent
extends CombatEvent

## Les fuyards, dans l'ordre de la rencontre.
var combatants: Array[Combatant] = []


func _init(p_combatants: Array[Combatant]) -> void:
	combatants = p_combatants
