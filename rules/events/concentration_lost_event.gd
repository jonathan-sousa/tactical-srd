## La Concentration de `combatant` est brisée : le sort préparé se dissipe.
class_name ConcentrationLostEvent
extends CombatEvent

## Sauvegarde ratée après des dégâts.
const DAMAGE := &"damage"
## Tombé inconscient, ou mort.
const DOWN := &"down"
## Un autre sort à Concentration, ou un sort préparé.
const REPLACED := &"replaced"

var combatant: Combatant
var reason: StringName
## Le sort qui prend fin ; `null` pour un sort préparé.
var spell: SpellDef


func _init(p_combatant: Combatant, p_reason: StringName, p_spell: SpellDef = null) -> void:
	combatant = p_combatant
	reason = p_reason
	spell = p_spell
