## Objets du trésor de *Mort à Freeport* (scène 15), construits dans le
## code comme ceux de Fixtures, et conformes à leur fiche (ce que vérifie
## fixtures_parity_test) : la lance, la lance +1, le bouclier +1 et la
## potion de soins.
extends RefCounted

const Fixtures := preload("res://tests/helpers/fixtures.gd")


## Lance, conforme à data/weapons/spear.tres.
static func spear() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"spear"
	weapon.display_name = "Lance"
	weapon.damage_dice = "1d6"
	weapon.versatile_damage_dice = "1d8"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.range_normal_feet = 20
	weapon.range_long_feet = 60
	weapon.properties = [WeaponDef.THROWN, WeaponDef.VERSATILE]
	weapon.mastery = WeaponDef.SAP
	return weapon


## Lance +1, conforme à data/weapons/spear_plus_one.tres.
static func spear_plus_one() -> WeaponDef:
	var weapon := spear()
	weapon.id = &"spear_plus_one"
	weapon.display_name = "Lance +1"
	weapon.magic_bonus = 1
	return weapon


## Bouclier +1, conforme à data/armor/shield_plus_one.tres.
static func shield_plus_one() -> ArmorDef:
	var armor := Fixtures.shield_armor()
	armor.id = &"shield_plus_one"
	armor.display_name = "Bouclier +1"
	armor.magic_bonus = 1
	return armor


## Potion de soins, conforme à data/magic_items/potion_of_healing.tres.
static func potion_of_healing() -> PotionDef:
	var potion := PotionDef.new()
	potion.id = &"potion_of_healing"
	potion.display_name = "Potion de soins"
	potion.short_name = "Potion"
	potion.healing_dice = "2d4+2"
	return potion
