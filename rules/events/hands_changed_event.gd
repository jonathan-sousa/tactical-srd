## Un combattant a sorti, rangé ou ramassé une arme.
class_name HandsChangedEvent
extends CombatEvent

var combatant: Combatant
var step: HandStep
## Par l'action Utiliser (deuxième objet du tour).
var utilize: bool


func _init(p_combatant: Combatant, p_step: HandStep, p_utilize: bool = false) -> void:
	combatant = p_combatant
	step = p_step
	utilize = p_utilize
