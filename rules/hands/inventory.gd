## Armes portées par un combattant : ce qui se compte en exemplaires, ce qui
## est porté ou rangé, et les armes reçues, gardées ou lâchées. Les données
## vivent dans Combatant (`weapons`, `quantities`, `found`, `held`, `lost`) ;
## ces règles pures les lisent et les modifient.
class_name Inventory
extends RefCounted


## Arme qui se compte en exemplaires (javelots, dagues) ? Les munitions
## d'un arc, elles, ne sont pas l'arc.
static func stacks(combatant: Combatant, weapon: WeaponDef) -> bool:
	return weapon.has_property(WeaponDef.THROWN) and combatant.quantities.has(weapon.id)


## Exemplaires portés, en main ou rangés.
static func carried(combatant: Combatant, weapon: WeaponDef) -> int:
	if stacks(combatant, weapon):
		return combatant.quantity(weapon)
	return 0 if combatant.lost.has(weapon.id) else 1


## Exemplaires rangés (portés, mais pas en main).
static func stowed(combatant: Combatant, weapon: WeaponDef) -> int:
	return carried(combatant, weapon) - combatant.held.count(weapon)


## Récupère une arme ramassée. Une arme qu'il n'avait pas rejoint
## `weapons` : une arme de lancer se compte alors en exemplaires, une arme à
## munitions arrive sans munitions. Renvoie l'exemplaire de `weapons`.
static func receive(combatant: Combatant, weapon: WeaponDef) -> WeaponDef:
	var own := _adopt(combatant, weapon)
	if stacks(combatant, own):
		combatant.quantities[own.id] = combatant.quantity(own) + 1
	else:
		combatant.lost.erase(own.id)
	return own


## Armes gardées d'un combat précédent (PartyMember.extra_weapons) : rangées,
## en plus de celles de sa fiche.
static func keep_found(combatant: Combatant, weapon: WeaponDef, count: int) -> void:
	var own := _adopt(combatant, weapon)
	if stacks(combatant, own):
		combatant.quantities[own.id] = combatant.quantity(own) + count
	combatant.found[own.id] = count


## Une arme tenue quitte ses mains et ce qu'il porte (lâchée au sol).
static func release(combatant: Combatant, weapon: WeaponDef) -> void:
	combatant.held.erase(weapon)
	if stacks(combatant, weapon):
		combatant.quantities[weapon.id] = combatant.quantity(weapon) - 1
	elif not combatant.lost.has(weapon.id):
		combatant.lost.append(weapon.id)


static func _adopt(combatant: Combatant, weapon: WeaponDef) -> WeaponDef:
	var own := combatant.weapon_by_id(weapon.id)
	if own != null:
		return own
	combatant.weapons.append(weapon)
	if weapon.has_property(WeaponDef.THROWN) or weapon.has_property(WeaponDef.AMMUNITION):
		combatant.quantities[weapon.id] = 0
	return weapon
