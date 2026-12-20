## Bouclier : une attaque vient de toucher le décideur, qui peut lancer le
## sort par sa réaction (ShieldSpell). L'attaque attend sa réponse, puis
## reprend, touchée ou ratée contre sa nouvelle CA.
class_name ShieldWindow
extends PendingDecision

## L'attaque qui touche, telle qu'elle est avant Bouclier.
var result: AttackResult
## Suite de l'attaque : Callable(result: AttackResult, dice: Dice) ->
## Array[CombatEvent].
var resume: Callable


func _init(p_result: AttackResult, p_resume: Callable) -> void:
	result = p_result
	resume = p_resume
	decider = p_result.target


func decline() -> Action:
	return DeclineShieldAction.new(decider)


## Lancer Bouclier seulement s'il fait rater l'attaque.
func ai_answer(_state: CombatState) -> Action:
	return automatic_answer()


func has_automatic_answer() -> bool:
	return true


func automatic_answer() -> Action:
	if ShieldSpell.turns_into_miss(result):
		return CastShieldAction.new(decider)
	return decline()
