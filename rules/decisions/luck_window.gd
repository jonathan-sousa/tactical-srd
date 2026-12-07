## Chance du Halfelin (Luck) : un d20 de `test` montre un 1. Son lanceur peut
## le relancer, et le nouveau jet s'impose. Le test reprend ensuite (voir
## D20Test, D20Tests.resume).
class_name LuckWindow
extends PendingDecision

var test: D20Test
## La capacité qui pose la question (la Chance du Halfelin) : l'invite
## affiche son nom.
var feature: Feature


func _init(p_test: D20Test, p_feature: Feature) -> void:
	test = p_test
	feature = p_feature
	decider = p_test.combatant


func decline() -> Action:
	return DeclineLuckAction.new(decider)


## L'IA relance toujours un 1.
func ai_answer(_state: CombatState) -> Action:
	return UseLuckAction.new(decider)


func has_automatic_answer() -> bool:
	return true


## Relancer le 1.
func automatic_answer() -> Action:
	return UseLuckAction.new(decider)
