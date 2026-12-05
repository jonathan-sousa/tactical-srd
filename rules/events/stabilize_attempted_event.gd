## Action Aider sur un allié mourant : test de Sagesse (Médecine) DD 10.
## Réussi, l'allié est stabilisé : il reste inconscient à 0 PV, sans jet
## contre la mort.
class_name StabilizeAttemptedEvent
extends CombatEvent

var helper: Combatant
var patient: Combatant
var roll: D20Roll
var bonus: int
var success: bool
## Un 1 a été relancé grâce à la Chance du Halfelin (`roll` est le nouveau jet).
var lucky: bool = false


func _init(p_helper: Combatant, p_patient: Combatant, p_roll: D20Roll, p_bonus: int, p_success: bool) -> void:
	helper = p_helper
	patient = p_patient
	roll = p_roll
	bonus = p_bonus
	success = p_success


func total() -> int:
	return roll.natural + bonus
