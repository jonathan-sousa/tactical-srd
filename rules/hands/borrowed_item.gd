## Un objet d'un personnage du groupe tenu par un autre combattant : un
## allié qui a ramassé la baguette lâchée par le Roublard, un gobelin qui a
## ramassé sa dague. L'objet reste à son propriétaire : il le retrouve au
## sol quand l'autre le lance ou le lâche, et le récupère après une victoire
## (Inventory.return_to_owners).
class_name BorrowedItem
extends RefCounted

## Qui le tient.
var holder: Combatant
var item: ItemDef
## À qui il appartient.
var owner: Combatant


func _init(p_holder: Combatant, p_item: ItemDef, p_owner: Combatant) -> void:
	holder = p_holder
	item = p_item
	owner = p_owner
