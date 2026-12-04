## Pousser (frappe à mains nues) : la cible a raté sa sauvegarde, et
## l'attaquant choisit de la repousser de 5 ft ou de la mettre à terre
## (« you either push it 5 feet away or cause it to have the Prone
## condition »). La suite attend ce choix (ChooseShoveAction).
class_name ShoveWindow
extends PendingDecision

var target: Combatant
## Case où la repousser (voir Grappling.push_cell).
var push_cell: Vector2i
## Déplacement suspendu par une attaque d'opportunité, à reprendre ensuite,
## ou `null`.
var reaction: ReactionWindow


func _init(p_shover: Combatant, p_target: Combatant, p_push_cell: Vector2i, p_reaction: ReactionWindow) -> void:
	decider = p_shover
	target = p_target
	push_cell = p_push_cell
	reaction = p_reaction


## Sans rien demander, et pour l'IA : mettre à terre plutôt que repousser.
func decline() -> Action:
	return ChooseShoveAction.new(decider, false)
