## Joue l'action préparée, par sa réaction : `response` est l'action
## concrète (l'attaque contre l'ennemi qui a déclenché, la case où aller,
## l'allié à aider…), marquée `readied`. Elle ne dépense rien du tour en
## cours, qui est celui d'un autre. Le déplacement suspendu reprend ensuite
## (voir CombatState.after_action).
class_name TriggerReadiedAction
extends Action

var response: Action


func _init(p_actor: Combatant, p_response: Action) -> void:
	super(p_actor)
	response = p_response


func answers() -> Script:
	return ReadyWindow


func _validate(state: CombatState) -> StringName:
	var window := state.pending as ReadyWindow
	if not window.plan.accepts(response, window.trigger):
		return NOT_READIED
	return response._validate(state)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReadyWindow
	state.pending = null
	actor.reaction_available = false
	Readying.clear_readied(state, actor)
	if window.move != null:
		state.suspended_moves.append(window.move)
	var events: Array[CombatEvent] = [ReadiedTakenEvent.new(actor, window.trigger, window.plan)]
	events.append_array(response._execute(state, dice))
	return events
