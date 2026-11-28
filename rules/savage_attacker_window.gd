## Savage Attacker (don) : une fois par tour, les dés de dégâts de l'arme
## sont lancés deux fois, et l'attaquant choisit le jet qu'il garde (« use
## either roll »). La suite de l'attaque attend ce choix.
class_name SavageAttackerWindow
extends PendingDecision

var result: AttackResult
## Les deux jets des dés de l'arme, dans l'ordre où ils ont été lancés.
var rolls: Array[DiceRoll] = []
## Suite de l'attaque avec le jet gardé :
## Callable(kept: DiceRoll, dice: Dice) -> Array[CombatEvent].
var resume: Callable


func _init(p_result: AttackResult, first: DiceRoll, second: DiceRoll, p_resume: Callable) -> void:
	result = p_result
	decider = p_result.attacker
	rolls = [first, second]
	resume = p_resume


## Indice du meilleur jet (le premier à égalité).
func best_index() -> int:
	return 1 if rolls[1].total > rolls[0].total else 0
