## Un geste des mains (SRD « Equipping and Unequipping Weapons »,
## « Interacting with Things ») : sortir un objet rangé, ranger un objet
## tenu, ou ramasser un objet au sol.
class_name HandStep
extends RefCounted

enum Kind { DRAW, STOW, PICK_UP }

var kind: Kind
## Objet de celui qui fait le geste (ou, pour PICK_UP, l'objet au sol).
var item: ItemDef
## Case de l'objet ramassé (PICK_UP).
var cell: Vector2i


func _init(p_kind: Kind, p_item: ItemDef, p_cell: Vector2i = Vector2i.ZERO) -> void:
	kind = p_kind
	item = p_item
	cell = p_cell
