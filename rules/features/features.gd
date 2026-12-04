## Le moteur interroge les capacités d'un combattant : une fonction par
## accroche de Feature, qui parcourt `definition.features` dans l'ordre de
## la fiche. Classe statique, comme Effects ou Stealth.
##
## Le moteur garde l'ordre des dés et les écritures : il pose la même
## question pour prévoir une attaque (AttackEstimate) et pour la résoudre
## (AttackSequence).
class_name Features
extends RefCounted


## Plus petite valeur d'un dé de dégâts de cette arme pour cet attaquant :
## la plus haute que donne une de ses capacités (Great Weapon Fighting : 3).
static func weapon_die_floor(attacker: Combatant, weapon: WeaponDef, ranged: bool) -> int:
	var lowest := 1
	for feature in attacker.definition.features:
		lowest = maxi(lowest, feature.weapon_die_floor(attacker, weapon, ranged))
	return lowest
