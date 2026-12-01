## Un test de compétence profite d'une aide (action Aider) : il est lancé
## avec l'avantage, et l'aide est dépensée.
class_name CheckAssistedEvent
extends CombatEvent

var combatant: Combatant
var helper: Combatant
var skill: StringName


func _init(p_combatant: Combatant, p_helper: Combatant, p_skill: StringName) -> void:
	combatant = p_combatant
	helper = p_helper
	skill = p_skill
