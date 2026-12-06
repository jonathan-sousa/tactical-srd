## Objets au sol (lâchés, lancés ou posés) : ce qu'il y a sur une
## case, ce qui est à portée de main, et ce qu'un combattant lâche.
## Règles pures sur l'état du combat.
class_name GroundItems
extends RefCounted


## Objet de cet identifiant posé sur `cell`, ou `null`.
static func item_at(state: CombatState, cell: Vector2i, item_id: StringName) -> GroundItem:
	for ground_item in state.ground:
		if ground_item.cell == cell and ground_item.item.id == item_id:
			return ground_item
	return null


## Objets posés sur `cell`.
static func items_at(state: CombatState, cell: Vector2i) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for ground_item in state.ground:
		if ground_item.cell == cell:
			found.append(ground_item)
	return found


## Objets que `actor` peut ramasser : dans sa case ou une case voisine
## (décision de MJ : à portée de main). Sa propre case d'abord.
static func items_in_reach(state: CombatState, actor: Combatant) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for ground_item in state.ground:
		if ground_item.cell == actor.cell:
			found.append(ground_item)
	for ground_item in state.ground:
		if ground_item.cell != actor.cell and GridPathfinder.chebyshev(ground_item.cell, actor.cell) <= 1:
			found.append(ground_item)
	return found


## Premier objet de cet identifiant que `actor` peut ramasser, ou `null`.
static func item_in_reach(state: CombatState, actor: Combatant, item_id: StringName) -> GroundItem:
	for ground_item in items_in_reach(state, actor):
		if ground_item.item.id == item_id:
			return ground_item
	return null


## Inconscient : il lâche ce qu'il tient, dans sa case (SRD « Unconscious » :
## « you drop whatever you're holding »).
static func drop_held(state: CombatState, combatant: Combatant) -> Array[CombatEvent]:
	if combatant.held.is_empty():
		return []
	var dropped: Array[ItemDef] = combatant.held.duplicate()
	for item in dropped:
		Inventory.release(combatant, item)
		var ground_item := GroundItem.new(item, combatant.cell, Inventory.owner_on_release(state, combatant, item))
		if item is MagicItemDef:
			# Les charges de la baguette restent dans la baguette.
			ground_item.charges = combatant.quantity_of(item.id)
			combatant.quantities.erase(item.id)
		state.ground.append(ground_item)
	return [ItemsDroppedEvent.new(combatant, dropped, combatant.cell)]
