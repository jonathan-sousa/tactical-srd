## Le déclencheur d'une action préparée s'est produit : `readier` peut
## réagir contre `enemy`, qui l'a rempli.
class_name ReadyTriggerOccurredEvent
extends CombatEvent

var readier: Combatant
var enemy: Combatant
var plan: ReadiedPlan


func _init(p_readier: Combatant, p_enemy: Combatant, p_plan: ReadiedPlan) -> void:
	readier = p_readier
	enemy = p_enemy
	plan = p_plan
