## Le déclencheur d'une action préparée vient de se produire : `decider`
## peut jouer sa réponse par sa réaction (TriggerReadiedAction) ou laisser
## passer (DeclineReadiedAction). Le tour en cours attend.
class_name ReadyWindow
extends PendingDecision

## L'ennemi qui a déclenché (cible d'une attaque préparée).
var enemy: Combatant
var plan: ReadiedPlan
## Déplacement suspendu par le déclencheur, à reprendre ensuite (sous la
## forme d'une fenêtre de réaction, voir Movement.resume_movement), ou
## `null`.
var move: ReactionWindow


func _init(p_readier: Combatant, p_enemy: Combatant, p_plan: ReadiedPlan, p_move: ReactionWindow) -> void:
	decider = p_readier
	enemy = p_enemy
	plan = p_plan
	move = p_move


## Les réponses jouables à ce déclencheur (voir ReadiedPlan.responses),
## celles que les règles acceptent maintenant, dans le même ordre. Vide pour
## un déplacement ou un sort, qui attendent une case ou des cibles.
func answers(state: CombatState) -> Array[TriggerReadiedAction]:
	var found: Array[TriggerReadiedAction] = []
	for response in plan.responses(state, enemy):
		var answer := TriggerReadiedAction.new(decider, response)
		if answer.validate(state).is_empty():
			found.append(answer)
	return found


## L'IA ne prépare jamais d'action ; par sécurité, elle laisserait passer.
func decline() -> Action:
	return DeclineReadiedAction.new(decider)
