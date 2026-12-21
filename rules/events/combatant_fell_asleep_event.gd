## Sommeil : une créature rate sa seconde sauvegarde et s'endort
## (condition Unconscious), à terre, jusqu'à la fin du sort.
class_name CombatantFellAsleepEvent
extends CombatEvent

var combatant: Combatant


func _init(p_combatant: Combatant) -> void:
	combatant = p_combatant
