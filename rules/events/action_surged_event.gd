## Un Guerrier a pris sa Fougue : une action de plus ce tour-ci.
class_name ActionSurgedEvent
extends CombatEvent

var combatant: Combatant


func _init(p_combatant: Combatant) -> void:
	combatant = p_combatant
