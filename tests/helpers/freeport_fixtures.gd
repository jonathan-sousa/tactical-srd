## Fiches des Boucliers jaunes (Mort à Freeport, scène 9) et objets qu'on
## trouve sur eux, construits dans le code comme ceux de Fixtures, et
## conformes à leur fiche (ce que vérifie fixtures_parity_test).
extends RefCounted

const Fixtures := preload("res://tests/helpers/fixtures.gd")
const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")
const MilosFixtures := preload("res://tests/helpers/milos_fixtures.gd")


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


## Milos (bloc du Cultist Fanatic), conforme à data/characters/milos.tres :
## sa Lame du pacte, Immobilisation de personne une fois par jour, sans
## emplacement de sort.
static func milos() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"milos"
	definition.display_name = "Milos"
	definition.strength = 11
	definition.dexterity = 14
	definition.constitution = 12
	definition.wisdom = 14
	definition.charisma = 13
	definition.max_hp = 44
	definition.armor_class = 13
	definition.initiative_bonus = 2
	definition.weapons = [MilosFixtures.pact_blade()]
	definition.monster = true
	var spellcasting := SpellcastingFeature.new()
	spellcasting.id = Feature.SPELLCASTING
	spellcasting.uses = 0
	definition.features = [spellcasting]
	definition.features.append_array(Fixtures.features([&"hold_person_per_day", &"command_per_day", &"pact_blade"]))
	definition.spells = [MilosFixtures.hold_person(), MilosFixtures.command()]
	definition.spellcasting_ability = Abilities.Ability.WISDOM
	definition.saving_throws = [Abilities.Ability.WISDOM]
	return definition


## Servant du temple (bloc du Cultist, cotte d'écailles, arbalète légère et dague), conforme à
## data/characters/temple_servant.tres.
static func temple_servant() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"temple_servant"
	definition.display_name = "Servant du temple"
	definition.short_name = "Servant"
	definition.strength = 11
	definition.dexterity = 12
	definition.wisdom = 11
	definition.max_hp = 9
	definition.armor_class = 15
	definition.initiative_bonus = 1
	definition.weapons = [Fixtures.light_crossbow(), Fixtures.dagger()]
	definition.monster = true
	definition.saving_throws = [Abilities.Ability.WISDOM]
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


## Morsure de l'homme-serpent dégénéré, conforme à
## data/natural_weapons/serpent_bite.tres : 1d4 poison, et la condition
## Empoisonné (Constitution DD 11).
static func serpent_bite() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"serpent_bite"
	weapon.display_name = "Morsure"
	weapon.damage_dice = "1d4"
	weapon.damage_type = DamageType.Type.POISON
	weapon.on_hit_condition = Effect.POISONED
	weapon.on_hit_save_dc = 11
	weapon.natural = true
	return weapon


## Homme-serpent dégénéré (bloc du Warrior Infantry, bouclier au lieu de la
## chemise de mailles, morsure), conforme à
## data/characters/serpent_degenerate.tres.
static func serpent_degenerate() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"serpent_degenerate"
	definition.display_name = "Homme-serpent dégénéré"
	definition.short_name = "Homme-serpent"
	definition.creature_type = &"monstrosity"
	definition.strength = 13
	definition.dexterity = 11
	definition.constitution = 11
	definition.intelligence = 6
	definition.wisdom = 11
	definition.charisma = 8
	definition.max_hp = 9
	definition.shield = Fixtures.shield_armor()
	definition.armor_class = 11
	definition.weapons = [serpent_bite(), TreasureFixtures.spear()]
	definition.monster = true
	definition.features = [Fixtures.feature(Feature.PACK_TACTICS)]
	return definition


## Squelette (bloc du Skeleton), conforme à data/characters/skeleton.tres :
## vulnérable aux dégâts contondants, immunisé contre le poison, Empoisonné
## et l'Épuisement.
static func skeleton() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"skeleton"
	definition.display_name = "Squelette"
	definition.creature_type = CharacterDef.UNDEAD
	definition.dexterity = 16
	definition.constitution = 15
	definition.intelligence = 6
	definition.wisdom = 8
	definition.charisma = 5
	definition.max_hp = 13
	definition.armor_class = 14
	definition.initiative_bonus = 3
	definition.weapons = [Fixtures.shortsword(), Fixtures.shortbow()]
	definition.monster = true
	definition.damage_vulnerabilities = [DamageType.Type.BLUDGEONING]
	definition.damage_immunities = [DamageType.Type.POISON]
	definition.condition_immunities = [Conditions.EXHAUSTION, Effect.POISONED]
	return definition
