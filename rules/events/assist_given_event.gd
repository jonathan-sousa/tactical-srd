## Action Aider, aide à un test (SRD « Assist an Ability Check ») : `ally`
## aura l'avantage à son prochain test de `skill`, avant le début du
## prochain tour de `helper`.
class_name AssistGivenEvent
extends CombatEvent

var helper: Combatant
var ally: Combatant
var skill: StringName


func _init(p_helper: Combatant, p_ally: Combatant, p_skill: StringName) -> void:
	helper = p_helper
	ally = p_ally
	skill = p_skill
