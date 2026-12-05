## Le déclencheur d'une action préparée s'est produit : `readier` peut
## réagir contre `trigger`.
class_name ReadyTriggerOccurredEvent
extends CombatEvent

var readier: Combatant
var trigger: Combatant
var plan: ReadiedPlan


func _init(p_readier: Combatant, p_trigger: Combatant, p_plan: ReadiedPlan) -> void:
	readier = p_readier
	trigger = p_trigger
	plan = p_plan
