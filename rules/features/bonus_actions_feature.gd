## Des actions qu'on peut prendre par une action bonus plutôt que par
## l'action du tour : Nimble Escape du Gobelin (SRD : « Disengage or Hide
## action as a Bonus Action »).
class_name BonusActionsFeature
extends Feature

## Identifiants des actions permises (StandardAction.DISENGAGE,
## HideAction.ID).
@export var actions: Array[StringName] = []


func allows_bonus_action(action_id: StringName) -> bool:
	return actions.has(action_id)
