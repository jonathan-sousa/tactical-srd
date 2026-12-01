## Une arme posée au sol : lancée (javelot, dague), ou lâchée par un
## combattant tombé inconscient. N'importe qui peut la ramasser.
class_name GroundItem
extends RefCounted

var weapon: WeaponDef
var cell: Vector2i
## Qui l'a lancée ou lâchée, ou `null` (posée là avant le combat). Une arme
## lâchée par un allié lui revient après le combat ; les autres sont à qui
## les ramasse (Combatant.found).
var owner: Combatant
## Charges d'un objet magique (la baguette) : elles le suivent au sol. -1
## pour une arme.
var charges: int = -1


func _init(p_weapon: WeaponDef, p_cell: Vector2i, p_owner: Combatant = null) -> void:
	weapon = p_weapon
	cell = p_cell
	owner = p_owner
