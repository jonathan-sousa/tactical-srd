## Un emplacement de sort est dépensé pour un sort préparé (action Préparer
## avec Lancer un sort) : le sort est lancé, son énergie gardée par la
## Concentration. `slots_left` : les emplacements qui restent.
class_name SpellSlotSpentEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var slots_left: int


func _init(p_combatant: Combatant, p_spell: SpellDef, p_slots_left: int) -> void:
	combatant = p_combatant
	spell = p_spell
	slots_left = p_slots_left
