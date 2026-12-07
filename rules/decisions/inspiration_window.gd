## Inspiration héroïque (SRD « Heroic Inspiration ») : son détenteur peut
## relancer un dé qu'il vient de lancer. Deux cas :
## - un d20 (`test`) : attaque, test, jet contre la mort, initiative ;
## - un dé de dégâts d'une attaque qui touche (`damage`), avec la suite de
##   l'attaque (`resume_damage`).
##
## Quand la proposer dépend de CombatState.inspiration_offer (après un échec,
## après chaque dé, jamais) : un réglage du joueur.
class_name InspirationWindow
extends PendingDecision

## Test d20 à relancer, ou `null` pour des dégâts.
var test: D20Test
## Attaque dont on peut relancer un dé de dégâts, ou `null`.
var damage: AttackResult
## Suite de l'attaque après les dégâts : Callable(dice: Dice) -> Array[CombatEvent].
var resume_damage: Callable


func _init(p_decider: Combatant) -> void:
	decider = p_decider


static func for_test(p_test: D20Test) -> InspirationWindow:
	var window := InspirationWindow.new(p_test.combatant)
	window.test = p_test
	return window


static func for_damage(result: AttackResult, resume: Callable) -> InspirationWindow:
	var window := InspirationWindow.new(result.attacker)
	window.damage = result
	window.resume_damage = resume
	return window


func decline() -> Action:
	return DeclineInspirationAction.new(decider)


## L'IA relance un d20 raté, jamais une réussite ni des dégâts.
func ai_answer(_state: CombatState) -> Action:
	return automatic_answer()


func has_automatic_answer() -> bool:
	return true


## Comme l'IA : relancer un d20 raté.
func automatic_answer() -> Action:
	if test != null and not test.is_success():
		return UseInspirationAction.new(decider)
	return decline()
