## Un objet posé au sol : arme lancée (javelot, dague), ou objet lâché par
## un combattant tombé inconscient. N'importe qui peut le ramasser.
class_name GroundItem
extends RefCounted

var item: ItemDef
var cell: Vector2i
## Qui l'a lancé ou lâché, ou `null` (posé là avant le combat). Un objet
## lâché par un allié lui revient après le combat ; les autres sont à qui
## les ramasse (Combatant.found).
var owner: Combatant
## Charges d'un objet magique (la baguette) : elles le suivent au sol. -1
## pour une arme.
var charges: int = -1


func _init(p_item: ItemDef, p_cell: Vector2i, p_owner: Combatant = null) -> void:
	item = p_item
	cell = p_cell
	owner = p_owner
