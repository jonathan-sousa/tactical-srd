## Un combattant joue son action préparée, par sa réaction.
class_name ReadiedActionTakenEvent
extends CombatEvent

var combatant: Combatant
var trigger: Combatant
var plan: ReadiedPlan


func _init(p_combatant: Combatant, p_trigger: Combatant, p_plan: ReadiedPlan) -> void:
	combatant = p_combatant
	trigger = p_trigger
	plan = p_plan
