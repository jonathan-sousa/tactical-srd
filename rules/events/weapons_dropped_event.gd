## Un combattant tombé inconscient a lâché ce qu'il tenait, dans sa case
## (SRD « Unconscious » : « you drop whatever you're holding »).
class_name WeaponsDroppedEvent
extends CombatEvent

var combatant: Combatant
var items: Array[ItemDef] = []
var cell: Vector2i


func _init(p_combatant: Combatant, p_items: Array[ItemDef], p_cell: Vector2i) -> void:
	combatant = p_combatant
	items = p_items
	cell = p_cell
