## Un geste des mains (SRD « Equipping and Unequipping Weapons »,
## « Interacting with Things ») : sortir une arme rangée, ranger une arme
## tenue, ou ramasser une arme au sol.
class_name HandStep
extends RefCounted

enum Kind { DRAW, STOW, PICK_UP }

var kind: Kind
## Arme de la fiche de celui qui fait le geste.
var weapon: WeaponDef
## Case de l'arme ramassée (PICK_UP).
var cell: Vector2i


func _init(p_kind: Kind, p_weapon: WeaponDef, p_cell: Vector2i = Vector2i.ZERO) -> void:
	kind = p_kind
	weapon = p_weapon
	cell = p_cell
