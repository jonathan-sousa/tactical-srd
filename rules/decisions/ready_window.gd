## Le déclencheur d'une action préparée vient de se produire : `decider`
## peut jouer sa réponse par sa réaction (TriggerReadiedAction) ou laisser
## passer (DeclineReadiedAction). Le tour en cours attend.
class_name ReadyWindow
extends PendingDecision

## L'ennemi qui a déclenché (cible d'une attaque préparée).
var trigger: Combatant
var plan: ReadiedPlan
## Déplacement suspendu par le déclencheur, à reprendre ensuite (sous la
## forme d'une fenêtre de réaction, voir Movement.resume_movement), ou
## `null`.
var move: ReactionWindow


func _init(p_readier: Combatant, p_trigger: Combatant, p_plan: ReadiedPlan, p_move: ReactionWindow) -> void:
	decider = p_readier
	trigger = p_trigger
	plan = p_plan
	move = p_move


## L'IA ne prépare jamais d'action ; par sécurité, elle laisserait passer.
func decline() -> Action:
	return DeclineReadiedAction.new(decider)
