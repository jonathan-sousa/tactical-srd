## Fougue (Guerrier niveau 2, SRD « Action Surge ») : « On your turn, you
## can take one additional action, except the Magic action. » Une
## utilisation, rendue par un repos court ou long.
##
## Elle se prend une fois l'action du tour dépensée : elle la rend
## (`CombatState.action_used`), et l'action regagnée ne peut pas être
## l'action Magie (`CombatState.surged`). La prendre avant ne servirait à
## rien : l'action du tour est encore là.
class_name ActionSurgeAction
extends Action

const ID := &"action_surge"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "action_surge"


func _cost(_state: CombatState) -> Cost:
	return Cost.FREE


func _validate(state: CombatState) -> StringName:
	if not actor.definition.has_feature(Feature.ACTION_SURGE):
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.ACTION_SURGE) <= 0:
		return NO_USES_LEFT
	if not state.action_used:
		return ACTION_NOT_USED
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	actor.spend_use(Feature.ACTION_SURGE)
	state.action_used = false
	state.surged = true
	return [ActionSurgedEvent.new(actor)]


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return ActionSurgeAction.new(actor)
