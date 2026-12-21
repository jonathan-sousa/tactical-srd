## Les quatre prétirés au niveau 2 (Mort à Freeport, après les Boucliers
## jaunes), construits dans le code depuis leur fiche de niveau 1, et
## conformes à leur fiche (ce que vérifie fixtures_parity_test). PV du
## niveau 2 : la valeur fixe du dé de vie + le modificateur de
## Constitution (SRD « Fixed Hit Points by Class »), +1 pour Thorgrim
## (Robustesse naine).
extends RefCounted

const Fixtures := preload("res://tests/helpers/fixtures.gd")


## Thorgrim, Clerc : 10 + 5 + 1 + 1 = 17 PV ; trois emplacements de sort, le
## Conduit divin après l'Incantation, et un cinquième sort préparé, Bouclier
## de la foi.
static func thorgrim_lvl2() -> CharacterDef:
	var definition := _level_two(Fixtures.thorgrim_lvl1(), &"thorgrim_lvl2", 17)
	definition.features.insert(1, Fixtures.feature(Feature.CHANNEL_DIVINITY))
	definition.spells.append(shield_of_faith())
	return definition


## Rollo, Guerrier : 12 + 6 + 2 = 20 PV ; Fougue et Esprit tactique, après
## Second souffle.
static func rollo_lvl2() -> CharacterDef:
	var definition := _level_two(Fixtures.rollo_lvl1(), &"rollo_lvl2", 20)
	# Two-Weapon Fighting, Savage Attacker, Second souffle, puis la Fougue et
	# l'Esprit tactique.
	definition.features.insert(3, Fixtures.feature(Feature.ACTION_SURGE))
	definition.features.insert(4, Fixtures.feature(Feature.TACTICAL_MIND))
	return definition


## Alaina, Roublarde : 10 + 5 + 2 = 17 PV ; la Ruse, après l'Attaque
## sournoise.
static func alaina_lvl2() -> CharacterDef:
	var definition := _level_two(Fixtures.alaina_lvl1(), &"alaina_lvl2", 17)
	definition.features.insert(2, Fixtures.feature(Feature.CUNNING_ACTION))
	return definition


## Malevir, Ensorceleur : 9 + 4 + 3 = 16 PV ; trois emplacements de sort, la
## Source de magie après la Sorcellerie innée, et Vague tonnante en plus de
## ses sorts préparés.
static func malevir_lvl2() -> CharacterDef:
	var definition := _level_two(Fixtures.malevir_lvl1(), &"malevir_lvl2", 16)
	definition.features.insert(2, Fixtures.feature(Feature.FONT_OF_MAGIC))
	definition.features.insert(3, Fixtures.feature(Feature.METAMAGIC))
	definition.spells.append(Fixtures.thunderwave())
	definition.spells.append(sleep())
	return definition


## Sommeil : une sphère de 5 ft de rayon à 60 ft, sauvegarde de Sagesse ;
## Concentration, une minute (10 rounds).
static func sleep() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"sleep"
	spell.display_name = "Sommeil"
	spell.verbal = true
	spell.somatic = true
	spell.level = 1
	spell.range_feet = 60
	spell.darts = 0
	spell.darts_per_level = 0
	spell.damage_dice = ""
	spell.area_shape = Area.Shape.SPHERE
	spell.area_feet = 5
	spell.save_ability = Abilities.Ability.WISDOM
	spell.area_effect = Effect.DROWSY
	spell.concentration_rounds = 10
	return spell


## Bouclier de la foi : action bonus, une créature à 60 ft, +2 à la CA ;
## Concentration, 10 minutes (100 rounds).
static func shield_of_faith() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"shield_of_faith"
	spell.display_name = "Bouclier de la foi"
	spell.level = 1
	spell.casting_time = SpellDef.CastingTime.BONUS_ACTION
	spell.range_feet = 60
	spell.darts = 1
	spell.darts_per_level = 0
	spell.damage_dice = ""
	spell.target_effect = Effect.SHIELD_OF_FAITH
	spell.concentration_rounds = 100
	return spell


static func _level_two(definition: CharacterDef, id: StringName, max_hp: int) -> CharacterDef:
	definition.id = id
	definition.level = 2
	definition.max_hp = max_hp
	return definition
