## Épargner les mourants : la créature mourante devient stable (voir
## HealingSpells). Elle reste inconsciente à 0 PV, sans plus de jet contre
## la mort.
class_name SpellStabilizedEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
var spell: SpellDef


func _init(p_combatant: Combatant, p_target: Combatant, p_spell: SpellDef) -> void:
	combatant = p_combatant
	target = p_target
	spell = p_spell
