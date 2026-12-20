## Un sort est lancé sur une créature, qui doit faire une sauvegarde (voir
## SaveSpells) : la cible et le DD.
class_name SaveSpellCastEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var target: Combatant
var dc: int


func _init(p_combatant: Combatant, p_spell: SpellDef, p_target: Combatant, p_dc: int) -> void:
	combatant = p_combatant
	spell = p_spell
	target = p_target
	dc = p_dc
