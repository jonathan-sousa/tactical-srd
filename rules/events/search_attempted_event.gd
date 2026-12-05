## Un combattant a pris l'action Chercher : test de Sagesse (Perception)
## contre le jet de Discrétion de chaque ennemi caché.
class_name SearchAttemptedEvent
extends CombatEvent

var combatant: Combatant
var roll: D20Roll
var bonus: int
## Ennemis trouvés, et le DD de chacun (le total de son jet de Discrétion).
var found: Array[Combatant] = []
var found_dcs: Array[int] = []
## Un 1 a été relancé grâce à la Chance du Halfelin (`roll` est le nouveau jet).
var lucky: bool = false


func _init(p_combatant: Combatant, p_roll: D20Roll, p_bonus: int) -> void:
	combatant = p_combatant
	roll = p_roll
	bonus = p_bonus


func total() -> int:
	return roll.natural + bonus
