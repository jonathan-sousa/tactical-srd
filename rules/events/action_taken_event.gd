## Un combattant a pris une action sans jet de dés (Foncer, Se désengager,
## Esquiver). `action` est l'un des codes de StandardAction.
class_name ActionTakenEvent
extends CombatEvent

var combatant: Combatant
var action: StringName
## Capacité qui la lui a fait prendre par une action bonus (Nimble Escape du
## Gobelin), ou `null` : par son action.
var bonus_action_feature: Feature


func _init(p_combatant: Combatant, p_action: StringName, p_bonus_action_feature: Feature = null) -> void:
	combatant = p_combatant
	action = p_action
	bonus_action_feature = p_bonus_action_feature
