## Objets portés par un combattant : ce qui se compte en exemplaires, ce qui
## est porté ou rangé, et les objets reçus, gardés ou lâchés. Les données
## vivent dans Combatant (`items`, `quantities`, `found`, `held`, `lost`) ;
## ces règles pures les lisent et les modifient.
class_name Inventory
extends RefCounted


## Objet qui se compte en exemplaires (javelots, dagues) ? Les munitions
## d'un arc, elles, ne sont pas l'arc ; les charges d'une baguette non plus.
static func stacks(combatant: Combatant, item: ItemDef) -> bool:
	return _is_thrown(item) and combatant.quantities.has(item.id)


## Exemplaires portés, en main ou rangés.
static func carried(combatant: Combatant, item: ItemDef) -> int:
	if stacks(combatant, item):
		return combatant.quantity_of(item.id)
	return 0 if combatant.lost.has(item.id) else 1


## Exemplaires rangés (portés, mais pas en main).
static func stowed(combatant: Combatant, item: ItemDef) -> int:
	return carried(combatant, item) - combatant.held.count(item)


## Récupère un objet ramassé. Un objet qu'il n'avait pas rejoint `items` :
## une arme de lancer se compte alors en exemplaires, une arme à munitions
## arrive sans munitions. Renvoie l'exemplaire de `items`.
static func receive(combatant: Combatant, item: ItemDef) -> ItemDef:
	var own := _adopt(combatant, item)
	if stacks(combatant, own):
		combatant.quantities[own.id] = combatant.quantity_of(own.id) + 1
	else:
		combatant.lost.erase(own.id)
	return own


## Objets gardés d'un combat précédent (PartyMember.extra_weapons) : rangés,
## en plus de ceux de sa fiche.
static func keep_found(combatant: Combatant, item: ItemDef, count: int) -> void:
	var own := _adopt(combatant, item)
	if stacks(combatant, own):
		combatant.quantities[own.id] = combatant.quantity_of(own.id) + count
	combatant.found[own.id] = count


## Un objet tenu quitte ses mains et ce qu'il porte (lâché au sol).
static func release(combatant: Combatant, item: ItemDef) -> void:
	combatant.held.erase(item)
	if stacks(combatant, item):
		combatant.quantities[item.id] = combatant.quantity_of(item.id) - 1
	elif not combatant.lost.has(item.id):
		combatant.lost.append(item.id)


static func _adopt(combatant: Combatant, item: ItemDef) -> ItemDef:
	var own := combatant.item_by_id(item.id)
	if own != null:
		return own
	combatant.items.append(item)
	var weapon := item as WeaponDef
	if weapon != null and (weapon.has_property(WeaponDef.THROWN) or weapon.has_property(WeaponDef.AMMUNITION)):
		combatant.quantities[weapon.id] = 0
	return item


static func _is_thrown(item: ItemDef) -> bool:
	var weapon := item as WeaponDef
	return weapon != null and weapon.has_property(WeaponDef.THROWN)
