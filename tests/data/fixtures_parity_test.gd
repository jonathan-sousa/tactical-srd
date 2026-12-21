## Les fiches construites dans le code (tests/helpers/fixtures.gd) valent
## celles du jeu (data/**/*.tres) : personnages, capacités, armes, armures,
## objets magiques et sorts. Ce que les tests vérifient avec elles vaut pour
## le jeu.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")
const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")
const FreeportFixtures := preload("res://tests/helpers/freeport_fixtures.gd")
const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")
const MilosFixtures := preload("res://tests/helpers/milos_fixtures.gd")
## Champs que les règles ne lisent pas : noms et images.
const PRESENTATION: Array[StringName] = [&"display_name", &"short_name", &"description", &"icon", &"ground_icon"]

var _registry: DataRegistry


func before() -> void:
	_registry = DataRegistry.load_from()


func test_fighter_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.fighter_lvl1(), _registry.character(&"fighter_lvl1"))


func test_rogue_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.rogue_lvl1(), _registry.character(&"rogue_lvl1"))


func test_thorgrim_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.thorgrim_lvl1(), _registry.character(&"thorgrim_lvl1"))


func test_rollo_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.rollo_lvl1(), _registry.character(&"rollo_lvl1"))


func test_alaina_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.alaina_lvl1(), _registry.character(&"alaina_lvl1"))


func test_malevir_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.malevir_lvl1(), _registry.character(&"malevir_lvl1"))


func test_the_level_two_sheets_match_the_game_sheets() -> void:
	_assert_same(LevelTwo.thorgrim_lvl2(), _registry.character(&"thorgrim_lvl2"))
	_assert_same(LevelTwo.rollo_lvl2(), _registry.character(&"rollo_lvl2"))
	_assert_same(LevelTwo.alaina_lvl2(), _registry.character(&"alaina_lvl2"))
	_assert_same(LevelTwo.malevir_lvl2(), _registry.character(&"malevir_lvl2"))


func test_goblin_warrior_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.goblin_warrior(), _registry.character(&"goblin_warrior"))


func test_goblin_minion_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.goblin_minion(), _registry.character(&"goblin_minion"))


func test_press_ganger_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.press_ganger(), _registry.character(&"press_ganger"))


func test_press_boss_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.press_boss(), _registry.character(&"press_boss"))


func test_the_yellow_shields_match_the_game_sheets() -> void:
	_assert_same(FreeportFixtures.yellow_shield(), _registry.character(&"yellow_shield"))
	_assert_same(FreeportFixtures.yellow_shield_archer(), _registry.character(&"yellow_shield_archer"))
	_assert_same(FreeportFixtures.rittoro(), _registry.character(&"rittoro"))
	_assert_same(FreeportFixtures.belko(), _registry.character(&"belko"))


func test_the_degenerate_serpent_person_matches_the_game_sheet() -> void:
	_assert_same(FreeportFixtures.serpent_degenerate(), _registry.character(&"serpent_degenerate"))


func test_the_skeleton_matches_the_game_sheet() -> void:
	_assert_same(FreeportFixtures.skeleton(), _registry.character(&"skeleton"))


func test_milos_matches_the_game_sheet() -> void:
	_assert_same(FreeportFixtures.milos(), _registry.character(&"milos"))


func test_the_temple_servant_matches_the_game_sheet() -> void:
	_assert_same(FreeportFixtures.temple_servant(), _registry.character(&"temple_servant"))


## Chaque capacité construite dans le code a les valeurs que lisent les
## règles : identifiant, script, utilisations, dés.
func test_fixture_features_match_the_game_features() -> void:
	var paths := _tres_in("res://data/features")
	assert_array(paths).is_not_empty()
	for path in paths:
		var written := load(path) as Feature
		assert_dict(_feature_values(Fixtures.feature(written.id))).is_equal(_feature_values(written))


## Chaque arme, armure, objet magique et sort du jeu a sa fiche construite
## dans le code, avec les mêmes valeurs (le sort d'un objet compris).
func test_fixture_items_match_the_game_items() -> void:
	var built: Dictionary[String, Resource] = {}
	for item: Resource in [
		Fixtures.greatsword(),
		Fixtures.flail(),
		Fixtures.javelin(),
		Fixtures.shortbow(),
		Fixtures.scimitar(),
		Fixtures.shortsword(),
		Fixtures.dagger(),
		Fixtures.longsword(),
		Fixtures.light_hammer(),
		Fixtures.light_crossbow(),
		Fixtures.club(),
		Fixtures.mace(),
		Fixtures.chain_mail(),
		Fixtures.shield_armor(),
		TreasureFixtures.shield_plus_one(),
		TreasureFixtures.spear(),
		TreasureFixtures.spear_plus_one(),
		TreasureFixtures.potion_of_healing(),
		FreeportFixtures.battleaxe(),
		FreeportFixtures.lucius_dagger(),
		FreeportFixtures.serpent_bite(),
		MilosFixtures.pact_blade(),
		MilosFixtures.hold_person(),
		MilosFixtures.command(),
		Fixtures.leather_armor(),
		Fixtures.studded_leather_armor(),
		Fixtures.wand_of_magic_missiles(),
		Fixtures.magic_missile(),
		Fixtures.fire_bolt(),
		Fixtures.ray_of_frost(),
		Fixtures.shocking_grasp(),
		Fixtures.burning_hands(),
		Fixtures.thunderwave(),
		Fixtures.cure_wounds(),
		Fixtures.healing_word(),
		Fixtures.spare_the_dying(),
		Fixtures.shield(),
		Fixtures.sacred_flame(),
		Fixtures.guiding_bolt(),
		Fixtures.bless(),
		LevelTwo.shield_of_faith(),
		LevelTwo.sleep(),
	]:
		built[_item_key(item)] = item
	var written: Dictionary[String, Resource] = {}
	for folder: String in [
		"res://data/weapons",
		"res://data/natural_weapons",
		"res://data/armor",
		"res://data/magic_items",
		"res://data/spells"
	]:
		for path in _tres_in(folder):
			var resource := load(path)
			written[_item_key(resource)] = resource
	assert_array(written.keys()).contains_exactly_in_any_order(built.keys())
	for key: String in written:
		if built.has(key):
			assert_dict(_resource_values(built[key])).is_equal(_resource_values(written[key]))


## Clé d'une fiche : son script et son identifiant (le bouclier et le sort
## Bouclier ont le même, `shield`).
func _item_key(item: Resource) -> String:
	return "%s:%s" % [(item.get_script() as Script).resource_path.get_file(), item.get(&"id")]


func _assert_same(built: CharacterDef, written: CharacterDef) -> void:
	assert_dict(_sheet_values(built)).is_equal(_sheet_values(written))


## Ce que les règles lisent d'une fiche (pas le nom court ni l'image).
func _sheet_values(definition: CharacterDef) -> Dictionary:
	var features: Array = []
	for feature in definition.features:
		features.append(_feature_values(feature))
	return {
		"id": definition.id,
		"abilities":
		[
			definition.strength,
			definition.dexterity,
			definition.constitution,
			definition.intelligence,
			definition.wisdom,
			definition.charisma,
		],
		"size": definition.size,
		"creature_type": definition.creature_type,
		"max_hp": definition.max_hp,
		"hit_die": definition.hit_die,
		"armor": definition.armor.id if definition.armor != null else &"",
		"shield": definition.shield.id if definition.shield != null else &"",
		"holy_symbol_on_shield": definition.holy_symbol_on_shield,
		"armor_class": definition.armor_class if definition.monster else 0,
		"speed_feet": definition.speed_feet,
		"proficiency_bonus": definition.proficiency_bonus,
		"initiative_bonus": definition.initiative_bonus,
		"weapons": _ids(definition.weapons),
		"weapon_quantities": definition.weapon_quantities,
		"held_at_start": _ids(definition.held_at_start),
		"level": definition.level,
		"features": features,
		"weapon_training": definition.weapon_training,
		"weapon_masteries": definition.weapon_masteries,
		"skill_bonuses": definition.skill_bonuses,
		"skill_proficiencies": definition.skill_proficiencies,
		"saving_throws": definition.saving_throws,
		"damage_resistances": definition.damage_resistances,
		"damage_vulnerabilities": definition.damage_vulnerabilities,
		"damage_immunities": definition.damage_immunities,
		"condition_immunities": definition.condition_immunities,
		"monster": definition.monster,
		"spells": _spell_ids(definition.spells),
		"spellcasting_ability": definition.spellcasting_ability,
		"species": definition.species,
		"background": definition.background,
	}


func _feature_values(feature: Feature) -> Dictionary:
	var values := {
		"id": feature.id,
		"script": feature.get_script(),
		"uses": feature.uses,
		"short_rest_regain": feature.short_rest_regain,
		"once_per_turn": feature.once_per_turn,
	}
	if feature is SneakAttackFeature:
		values["dice"] = (feature as SneakAttackFeature).dice
	elif feature is AdvantageDamageFeature:
		values["dice"] = (feature as AdvantageDamageFeature).dice
	elif feature is SecondWindFeature:
		values["dice"] = (feature as SecondWindFeature).healing_dice
	elif feature is BonusActionsFeature:
		values["actions"] = (feature as BonusActionsFeature).actions
	elif feature is GreatWeaponFightingFeature:
		values["die_floor"] = (feature as GreatWeaponFightingFeature).die_floor
	elif feature is SavingThrowAdvantageFeature:
		values["abilities"] = (feature as SavingThrowAdvantageFeature).abilities
		values["conditions"] = (feature as SavingThrowAdvantageFeature).conditions
	elif feature is MagicInitiateFeature:
		values["spell"] = (feature as MagicInitiateFeature).spell.id
	elif feature is WeaponRiderFeature:
		values["weapon"] = (feature as WeaponRiderFeature).weapon.id
		values["dice"] = (feature as WeaponRiderFeature).dice
	return values


func _ids(weapons: Array[WeaponDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for weapon in weapons:
		ids.append(weapon.id)
	return ids


func _spell_ids(spells: Array[SpellDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for spell in spells:
		ids.append(spell.id)
	return ids


## Les fichiers .tres d'un dossier de data/.
func _tres_in(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "tres":
			paths.append(folder.path_join(file))
	return paths


## Les champs d'une ressource de contenu que les règles lisent : ses
## variables de script enregistrées, hors PRESENTATION ; une ressource
## imbriquée (le sort d'un objet) est comparée champ par champ.
func _resource_values(resource: Resource) -> Dictionary:
	var values := {"script": resource.get_script()}
	for property in resource.get_property_list():
		var usage: int = property["usage"]
		var name: StringName = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 or usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		if PRESENTATION.has(name):
			continue
		var value: Variant = resource.get(name)
		values[name] = _resource_values(value) if value is Resource else value
	return values
