## Chance du Halfelin (Luck) : un d20 de `test` montre un 1. Son lanceur peut
## le relancer, et le nouveau jet s'impose. Le test reprend ensuite (voir
## D20Test, CombatState.continue_test).
class_name LuckWindow
extends PendingDecision

## Réglage d'options qui répond à cette question (Settings), écrit dans
## le fichier des options.
const CHOICE_KEY := "halfling_luck"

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


func choice_key() -> String:
	return CHOICE_KEY


func automatic_answer(always: bool) -> Action:
	return UseLuckAction.new(decider) if always else decline()
