## Objets portés par un combattant : ce qui se compte en exemplaires, ce qui
## est porté ou rangé, et les objets reçus, gardés ou lâchés. Les données
## vivent dans Combatant (`items`, `quantities`, `found`, `held`, `lost`) ;
## ces règles pures les lisent et les modifient.
class_name Inventory
extends RefCounted


## Objet qui se compte en exemplaires (javelots, dagues, potions) ? Les
## munitions d'un arc, elles, ne sont pas l'arc ; les charges d'une baguette
## non plus.
static func stacks(combatant: Combatant, item: ItemDef) -> bool:
	return counts(item) and combatant.quantities.has(item.id)


## Objet qui se compte en exemplaires, quel que soit celui qui le porte :
## une arme de lancer ou une potion.
static func counts(item: ItemDef) -> bool:
	return _is_thrown(item) or item is PotionDef


## Un exemplaire bu (la potion) : il ne revient pas après le combat.
static func consume(combatant: Combatant, item: ItemDef) -> void:
	combatant.quantities[item.id] = maxi(combatant.quantity_of(item.id) - 1, 0)
	if combatant.found.has(item.id):
		combatant.found[item.id] = maxi(combatant.found[item.id] - 1, 0)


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


## Objets gardés d'un combat précédent (PartyMember.extra_items) : rangés,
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


## Ramasse `item` (l'exemplaire de `holder`), qui appartenait à `owner`
## (GroundItem.owner) : il est trouvé s'il n'était à personne ou à un ennemi,
## emprunté s'il est à un personnage du groupe (BorrowedItem).
static func note_picked_up(state: CombatState, holder: Combatant, item: ItemDef, owner: Combatant) -> void:
	if owner != null and owner != holder and owner.side == Combatant.Side.PLAYER:
		state.borrowed.append(BorrowedItem.new(holder, item, owner))
	elif owner == null or owner.side != holder.side:
		holder.found[item.id] = holder.found.get(item.id, 0) + 1


## À qui appartient l'objet que `holder` lance ou lâche : au personnage à qui
## il l'avait pris (le dernier ramassé), sinon à lui.
static func owner_on_release(state: CombatState, holder: Combatant, item: ItemDef) -> Combatant:
	var entry := _borrowed_by(state, holder, item)
	if entry == null:
		return holder
	state.borrowed.erase(entry)
	return entry.owner


## L'objet que `holder` tenait est détruit (la baguette tombée en poussière) :
## s'il l'avait pris à un personnage, celui-ci ne le retrouvera pas.
static func destroy(state: CombatState, holder: Combatant, item: ItemDef) -> void:
	var concerned: Array[Combatant] = [holder, owner_on_release(state, holder, item)]
	for combatant in concerned:
		combatant.held.erase(item)
		combatant.items.erase(combatant.item_by_id(item.id))
		combatant.found.erase(item.id)
		combatant.quantities.erase(item.id)
		combatant.lost.erase(item.id)


## Tout se récupère après une victoire : chaque objet d'un personnage du
## groupe lui revient, du sol ou des mains d'un autre, avec les charges qui
## restent dans un objet magique. Les objets qui se comptent (dagues,
## javelots) ne bougent pas : ceux de la fiche reviennent d'eux-mêmes au
## combat suivant (PartyMember).
static func return_to_owners(state: CombatState) -> void:
	for ground_item: GroundItem in state.ground.duplicate():
		var owner := ground_item.owner
		if owner != null and owner.side == Combatant.Side.PLAYER and not stacks(owner, ground_item.item):
			state.ground.erase(ground_item)
			_give_back(owner, ground_item.item, ground_item.charges)
	for entry in state.borrowed:
		if stacks(entry.owner, entry.item):
			continue
		var charges := entry.holder.quantity_of(entry.item.id) if entry.item is MagicItemDef else -1
		entry.holder.held.erase(entry.item)
		entry.holder.items.erase(entry.item)
		entry.holder.quantities.erase(entry.item.id)
		_give_back(entry.owner, entry.item, charges)
	state.borrowed.clear()


static func _give_back(owner: Combatant, item: ItemDef, charges: int) -> void:
	owner.lost.erase(item.id)
	if charges >= 0:
		owner.quantities[item.id] = charges


static func _borrowed_by(state: CombatState, holder: Combatant, item: ItemDef) -> BorrowedItem:
	for i in range(state.borrowed.size() - 1, -1, -1):
		var entry := state.borrowed[i]
		if entry.holder == holder and entry.item.id == item.id:
			return entry
	return null


static func _adopt(combatant: Combatant, item: ItemDef) -> ItemDef:
	var own := combatant.item_by_id(item.id)
	if own != null:
		return own
	combatant.items.append(item)
	var weapon := item as WeaponDef
	if weapon != null and (weapon.has_property(WeaponDef.THROWN) or weapon.has_property(WeaponDef.AMMUNITION)):
		combatant.quantities[weapon.id] = 0
	elif item is PotionDef:
		combatant.quantities[item.id] = 0
	return item


static func _is_thrown(item: ItemDef) -> bool:
	var weapon := item as WeaponDef
	return weapon != null and weapon.has_property(WeaponDef.THROWN)
