## Bouclier est lancé par une créature touchée (voir ShieldSpell) : sa CA
## jusqu'au début de son prochain tour, et les emplacements qui restent.
class_name ShieldCastEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var armor_class: int
var slots_left: int
## Capacité qui l'a fait lancer sans emplacement (Magic Initiate), `null`
## s'il a pris un emplacement.
var free_cast: Feature = null


func _init(p_combatant: Combatant, p_spell: SpellDef, p_armor_class: int, p_slots_left: int) -> void:
	combatant = p_combatant
	spell = p_spell
	armor_class = p_armor_class
	slots_left = p_slots_left
