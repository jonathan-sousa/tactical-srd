## Style de combat Great Weapon Fighting (SRD « Fighting Style ») : avec
## une arme de corps à corps tenue à deux mains (ou polyvalente), maniée au
## corps à corps, chaque 1 ou 2 d'un dé de dégâts compte comme un 3.
class_name GreatWeaponFightingFeature
extends Feature

## Valeur que prend un dé de dégâts plus bas.
@export var die_floor: int = 3


func weapon_die_floor(_attacker: Combatant, weapon: WeaponDef, ranged: bool) -> int:
	if ranged or not (weapon.has_property(WeaponDef.TWO_HANDED) or weapon.has_property(WeaponDef.VERSATILE)):
		return 1
	return die_floor
