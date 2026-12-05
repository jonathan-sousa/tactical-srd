## Joue l'action préparée, par sa réaction : `response` est l'action
## concrète (l'attaque contre l'ennemi qui a déclenché, la case où aller,
## l'allié à aider…), marquée `readied`. Elle ne dépense rien du tour en
## cours, qui est celui d'un autre. Le déplacement suspendu reprend ensuite
## (voir CombatState.after_action).
class_name TriggerReadiedAction
extends Action

const ID := &"trigger_readied"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "trigger_readied"

var response: Action


func _init(p_actor: Combatant, p_response: Action) -> void:
	super(p_actor)
	response = p_response


func answers() -> Script:
	return ReadyWindow


func _cost(_state: CombatState) -> Cost:
	return Cost.REACTION


func _validate(state: CombatState) -> StringName:
	var window := state.pending as ReadyWindow
	if not window.plan.accepts(response, window.enemy):
		return NOT_READIED
	return response._validate(state)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReadyWindow
	state.pending = null
	actor.reaction_available = false
	Ready.clear_readied(state, actor)
	if window.move != null:
		state.suspended_moves.append(window.move)
	var events: Array[CombatEvent] = [ReadiedActionTakenEvent.new(actor, window.enemy, window.plan)]
	events.append_array(response._execute(state, dice))
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD, "response": response.to_dict()}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide. La réponse ne peut être ni une autre réponse préparée ni
## Préparer : un fichier modifié à la main ne fait pas lire une imbrication
## sans fin.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	if typeof(entry.get("response")) != TYPE_DICTIONARY:
		return null
	var response_type: Variant = (entry["response"] as Dictionary).get("type")
	if response_type in [RECORD, ReadyAction.RECORD]:
		return null
	var inner := CombatRecord.action_from_dict(state, actor, entry["response"])
	if inner == null:
		return null
	inner.readied = true
	return TriggerReadiedAction.new(actor, inner)
