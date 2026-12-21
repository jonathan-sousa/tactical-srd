## Esprit tactique (TacticalMindFeature) : un test de caractéristique vient
## d'échouer. Son lanceur peut y ajouter 1d10, pour une utilisation de Second
## souffle, dépensée seulement si le test réussit alors. Le test reprend
## ensuite (voir D20Tests.resume).
class_name TacticalMindWindow
extends PendingDecision

var test: D20Test


func _init(p_test: D20Test) -> void:
	test = p_test
	decider = p_test.combatant


func decline() -> Action:
	return DeclineTacticalMindAction.new(decider)


## L'IA ajoute toujours le d10 : s'il ne suffit pas, il ne coûte rien.
func ai_answer(_state: CombatState) -> Action:
	return UseTacticalMindAction.new(decider)


func has_automatic_answer() -> bool:
	return true


func automatic_answer() -> Action:
	return UseTacticalMindAction.new(decider)
