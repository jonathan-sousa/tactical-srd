## Un combattant prépare une action (action Préparer).
class_name ReadiedEvent
extends CombatEvent

var plan: ReadiedPlan


func _init(p_plan: ReadiedPlan) -> void:
	plan = p_plan
