## Une arme posée au sol : lancée (javelot, dague), ou lâchée par un
## combattant tombé inconscient. Qui a sur sa fiche une arme de même
## identifiant peut la ramasser.
class_name GroundItem
extends RefCounted

var weapon: WeaponDef
var cell: Vector2i


func _init(p_weapon: WeaponDef, p_cell: Vector2i) -> void:
	weapon = p_weapon
	cell = p_cell
