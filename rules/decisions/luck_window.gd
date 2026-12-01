## Chance du Halfelin (Luck) : un d20 de `test` montre un 1. Son lanceur peut
## le relancer, et le nouveau jet s'impose. Le test reprend ensuite (voir
## D20Test, CombatState.continue_test).
class_name LuckWindow
extends PendingDecision

var test: D20Test


func _init(p_test: D20Test) -> void:
	test = p_test
	decider = p_test.combatant
