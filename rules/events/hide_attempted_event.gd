## Un combattant a tenté de se cacher (action Se cacher) : jet de Dextérité
## (Discrétion) contre DD 15.
class_name HideAttemptedEvent
extends CombatEvent

var combatant: Combatant
var roll: D20Roll
var bonus: int
var success: bool
## Par une action bonus (Nimble Escape du Gobelin) plutôt qu'une action.
var bonus_action: bool
## Un 1 a été relancé grâce à la Chance du Halfelin (`roll` est le nouveau jet).
var lucky: bool = false


func _init(p_combatant: Combatant, p_roll: D20Roll, p_bonus: int, p_success: bool, p_bonus_action: bool) -> void:
	combatant = p_combatant
	roll = p_roll
	bonus = p_bonus
	success = p_success
	bonus_action = p_bonus_action


func total() -> int:
	return roll.natural + bonus
