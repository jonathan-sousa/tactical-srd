## Un sort de zone est lancé (voir AreaSpells) : sa zone, les créatures
## prises dedans (dans l'ordre où elles font leur sauvegarde) et le DD.
class_name AreaSpellCastEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var direction: Vector2i
var cells: Array[Vector2i] = []
var targets: Array[Combatant] = []
var dc: int
## Emplacements de sort restants après celui-ci.
var slots_left: int
## Capacité qui l'a fait lancer sans emplacement (Magic Initiate), `null`
## s'il a pris un emplacement.
var free_cast: Feature = null


func _init(
	p_combatant: Combatant,
	p_spell: SpellDef,
	p_direction: Vector2i,
	p_cells: Array[Vector2i],
	p_targets: Array[Combatant],
	p_dc: int,
	p_slots_left: int
) -> void:
	combatant = p_combatant
	spell = p_spell
	direction = p_direction
	cells = p_cells
	targets = p_targets
	dc = p_dc
	slots_left = p_slots_left
