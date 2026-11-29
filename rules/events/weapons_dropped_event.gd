## Un combattant tombé inconscient a lâché ce qu'il tenait, dans sa case
## (SRD « Unconscious » : « you drop whatever you're holding »).
class_name WeaponsDroppedEvent
extends CombatEvent

var combatant: Combatant
var weapons: Array[WeaponDef] = []
var cell: Vector2i


func _init(p_combatant: Combatant, p_weapons: Array[WeaponDef], p_cell: Vector2i) -> void:
	combatant = p_combatant
	weapons = p_weapons
	cell = p_cell
