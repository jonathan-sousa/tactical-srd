## Un combattant joue son action préparée, par sa réaction.
class_name ReadiedActionTakenEvent
extends CombatEvent

var combatant: Combatant
var enemy: Combatant
var plan: ReadiedPlan


func _init(p_combatant: Combatant, p_enemy: Combatant, p_plan: ReadiedPlan) -> void:
	combatant = p_combatant
	enemy = p_enemy
	plan = p_plan
