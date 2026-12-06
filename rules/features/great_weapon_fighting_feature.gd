## Style de combat Great Weapon Fighting (SRD « Fighting Style ») : avec
## une arme de corps à corps à Deux mains ou Polyvalente, tenue à deux mains
## (l'autre main libre) et maniée au corps à corps, chaque 1 ou 2 d'un dé de
## dégâts de l'arme compte comme un 3. Les dés en plus (Attaque sournoise)
## n'en profitent pas : voir docs/rules-deviations.md.
class_name GreatWeaponFightingFeature
extends Feature

## Valeur que prend un dé de dégâts plus bas.
@export var die_floor: int = 3


func weapon_die_floor(attacker: Combatant, weapon: WeaponDef, ranged: bool) -> int:
	if ranged or not (weapon.has_property(WeaponDef.TWO_HANDED) or weapon.has_property(WeaponDef.VERSATILE)):
		return 1
	if attacker.held.any(func(item: ItemDef) -> bool: return item.id != weapon.id):
		return 1
	return die_floor
