## Un Guerrier a ajouté le d10 de son Esprit tactique à un test raté.
## `spent` : le test a réussi, une utilisation de Second souffle est
## dépensée.
class_name TacticalMindUsedEvent
extends CombatEvent

var combatant: Combatant
var roll: int
var spent: bool


func _init(p_combatant: Combatant, p_roll: int, p_spent: bool) -> void:
	combatant = p_combatant
	roll = p_roll
	spent = p_spent
