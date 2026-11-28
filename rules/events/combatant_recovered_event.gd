## Après une victoire, un personnage stabilisé regagne 1 PV au bout de
## 1d4 heures (SRD « Stabilizing a Character ») : il reprend connaissance.
class_name CombatantRecoveredEvent
extends CombatEvent

var combatant: Combatant
## Heures passées avant qu'il ne reprenne connaissance (1d4).
var hours: int


func _init(p_combatant: Combatant, p_hours: int) -> void:
	combatant = p_combatant
	hours = p_hours
