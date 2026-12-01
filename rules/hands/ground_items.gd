## Objets au sol (armes lâchées, lancées ou posées) : ce qu'il y a sur une
## case, ce qui est à portée de main, et ce qu'un combattant lâche.
## Règles pures sur l'état du combat.
class_name GroundItems
extends RefCounted


## Arme de cet identifiant posée sur `cell`, ou `null`.
static func item_at(state: CombatState, cell: Vector2i, weapon_id: StringName) -> GroundItem:
	for item in state.ground:
		if item.cell == cell and item.weapon.id == weapon_id:
			return item
	return null


## Armes posées sur `cell`.
static func items_at(state: CombatState, cell: Vector2i) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for item in state.ground:
		if item.cell == cell:
			found.append(item)
	return found


## Armes que `actor` peut ramasser : dans sa case ou une case voisine (décision
## de MJ : à portée de main). Sa propre case d'abord.
static func items_in_reach(state: CombatState, actor: Combatant) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for item in state.ground:
		if item.cell == actor.position:
			found.append(item)
	for item in state.ground:
		if item.cell != actor.position and GridPathfinder.chebyshev(item.cell, actor.position) <= 1:
			found.append(item)
	return found


## Première arme de cet identifiant que `actor` peut ramasser, ou `null`.
static func item_in_reach(state: CombatState, actor: Combatant, weapon_id: StringName) -> GroundItem:
	for item in items_in_reach(state, actor):
		if item.weapon.id == weapon_id:
			return item
	return null


## Inconscient : il lâche ce qu'il tient, dans sa case (SRD « Unconscious » :
## « you drop whatever you're holding »).
static func drop_held(state: CombatState, combatant: Combatant) -> Array[CombatEvent]:
	if combatant.held.is_empty():
		return []
	var dropped: Array[WeaponDef] = combatant.held.duplicate()
	for weapon in dropped:
		Inventory.release(combatant, weapon)
		var item := GroundItem.new(weapon, combatant.position, combatant)
		if weapon.kind == WeaponDef.Kind.ITEM:
			# Les charges de la baguette restent dans la baguette.
			item.charges = combatant.quantity_of(weapon.id)
			combatant.quantities.erase(weapon.id)
		state.ground.append(item)
	return [WeaponsDroppedEvent.new(combatant, dropped, combatant.position)]
