## La Concentration de `combatant` est brisée : le sort préparé se dissipe.
class_name ConcentrationLostEvent
extends CombatEvent

## Sauvegarde ratée après des dégâts.
const DAMAGE := &"damage"
## Tombé inconscient, ou mort.
const DOWN := &"down"

var combatant: Combatant
var reason: StringName


func _init(p_combatant: Combatant, p_reason: StringName) -> void:
	combatant = p_combatant
	reason = p_reason
