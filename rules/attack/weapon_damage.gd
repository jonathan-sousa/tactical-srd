## Dégâts d'une arme pour une attaque donnée (SRD 5.2.1 « Weapons ») : le
## dé, et le modificateur ajouté.
##
## - Polyvalente (« Versatile ») : le dé entre parenthèses quand l'arme est
##   maniée à deux mains pour une attaque au corps à corps. L'arme est tenue
##   à deux mains quand l'autre main ne tient rien (comme pour Great Weapon
##   Fighting, voir docs/rules-deviations.md).
## - Attaque de la main libre (propriété Légère) : pas de modificateur, sauf
##   s'il est négatif, ou si une capacité l'ajoute (Combat à deux armes).
## - Arme magique (« Weapon, +1 ») : son bonus s'ajoute aux dégâts, main
##   libre comprise.
##
## Le moteur pose ces questions pour prévoir une attaque (AttackEstimate) et
## pour la résoudre (AttackResolver), et la fiche les affiche : une seule
## version de la règle.
class_name WeaponDamage
extends RefCounted


## Dés de dégâts de `weapon`, sans modificateur.
static func dice(attacker: Combatant, weapon: WeaponDef, ranged: bool) -> DiceExpression:
	if not ranged and is_held_in_two_hands(attacker, weapon) and not weapon.versatile_damage_dice.is_empty():
		return DiceExpression.parse(weapon.versatile_damage_dice)
	return weapon.base_damage()


## Modificateur ajouté aux dégâts de `weapon` (`off_hand` : attaque de la
## main libre) : celui de la caractéristique, plus le bonus d'une arme
## magique, qui compte aussi pour la main libre.
static func modifier(attacker: Combatant, weapon: WeaponDef, off_hand: bool) -> int:
	var value := attacker.damage_modifier(weapon)
	if off_hand and not Features.adds_off_hand_modifier(attacker):
		value = mini(value, 0)
	return value + weapon.magic_bonus


## L'arme est-elle tenue à deux mains : une arme Deux mains ou Polyvalente,
## et l'autre main libre (ni arme, ni bouclier) ?
static func is_held_in_two_hands(attacker: Combatant, weapon: WeaponDef) -> bool:
	if not (weapon.has_property(WeaponDef.TWO_HANDED) or weapon.has_property(WeaponDef.VERSATILE)):
		return false
	if attacker.hand_count() < Hands.COUNT:
		return false
	return not attacker.held.any(func(item: ItemDef) -> bool: return item.id != weapon.id)
