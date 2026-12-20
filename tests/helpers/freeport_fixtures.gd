## Fiches des Boucliers jaunes (Mort à Freeport, scène 9) et objets qu'on
## trouve sur eux, construits dans le code comme ceux de Fixtures, et
## conformes à leur fiche (ce que vérifie fixtures_parity_test).
extends RefCounted

const Fixtures := preload("res://tests/helpers/fixtures.gd")


## Hache d'armes, conforme à data/weapons/battleaxe.tres.
static func battleaxe() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"battleaxe"
	weapon.display_name = "Hache d'armes"
	weapon.damage_dice = "1d8"
	weapon.versatile_damage_dice = "1d10"
	weapon.damage_type = DamageType.Type.SLASHING
	weapon.properties = [WeaponDef.VERSATILE]
	return weapon


## La dague de Lucius, une dague comme les autres, conforme à
## data/weapons/lucius_dagger.tres.
static func lucius_dagger() -> WeaponDef:
	var weapon := Fixtures.dagger()
	weapon.id = &"lucius_dagger"
	weapon.display_name = "Dague de Lucius"
	return weapon


## Bouclier jaune (bloc du Guard), conforme à data/characters/yellow_shield.tres.
static func yellow_shield() -> CharacterDef:
	var definition := _guard(&"yellow_shield")
	definition.display_name = "Bouclier jaune"
	definition.shield = Fixtures.shield_armor()
	definition.weapons = [Fixtures.shortsword()]
	return definition


## Arbalétrier jaune (bloc du Guard, sans bouclier), conforme à
## data/characters/yellow_shield_archer.tres.
static func yellow_shield_archer() -> CharacterDef:
	var definition := _guard(&"yellow_shield_archer")
	definition.display_name = "Arbalétrier jaune"
	definition.short_name = "Arbalétrier"
	definition.weapons = [Fixtures.light_crossbow(), Fixtures.shortsword()]
	return definition


## Rittoro, chef des Boucliers jaunes (bloc du Tough), conforme à
## data/characters/rittoro.tres.
static func rittoro() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"rittoro"
	definition.display_name = "Rittoro"
	definition.strength = 15
	definition.dexterity = 12
	definition.constitution = 14
	definition.charisma = 11
	definition.max_hp = 32
	definition.shield = Fixtures.shield_armor()
	definition.armor_class = 12
	definition.initiative_bonus = 1
	definition.weapons = [battleaxe()]
	definition.monster = true
	definition.features = Fixtures.features([Feature.PACK_TACTICS])
	return definition


## Belko, l'adepte des Boucliers jaunes (bloc du Cultist, Trait de feu),
## conforme à data/characters/belko.tres.
static func belko() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"belko"
	definition.display_name = "Belko"
	definition.strength = 11
	definition.dexterity = 12
	definition.constitution = 10
	definition.wisdom = 11
	definition.charisma = 14
	definition.max_hp = 9
	definition.armor_class = 12
	definition.initiative_bonus = 1
	definition.weapons = [Fixtures.dagger()]
	definition.monster = true
	definition.features = Fixtures.features([Feature.SPELLCASTING])
	definition.spells = [Fixtures.fire_bolt()]
	definition.spellcasting_ability = Abilities.Ability.CHARISMA
	return definition


static func _guard(id: StringName) -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = id
	definition.strength = 13
	definition.dexterity = 12
	definition.constitution = 12
	definition.wisdom = 11
	definition.max_hp = 11
	definition.armor_class = 14
	definition.initiative_bonus = 1
	definition.monster = true
	definition.skill_bonuses = {CharacterDef.PERCEPTION: 2}
	return definition
