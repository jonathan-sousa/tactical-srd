## Les fiches construites dans le code (tests/helpers/fixtures.gd) valent
## celles du jeu (data/characters/*.tres) : ce que les tests vérifient avec
## elles vaut pour le jeu.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _registry: DataRegistry


func before() -> void:
	_registry = DataRegistry.load_from()


func test_fighter_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.fighter_lvl1(), _registry.character(&"fighter_lvl1"))


func test_rogue_lvl1_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.rogue_lvl1(), _registry.character(&"rogue_lvl1"))


func test_goblin_warrior_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.goblin_warrior(), _registry.character(&"goblin_warrior"))


func test_goblin_minion_matches_the_game_sheet() -> void:
	_assert_same(Fixtures.goblin_minion(), _registry.character(&"goblin_minion"))


## Chaque capacité construite dans le code a les valeurs que lisent les
## règles : identifiant, script, utilisations, dés.
func test_fixture_features_match_the_game_features() -> void:
	for file in DirAccess.get_files_at("res://data/features"):
		if file.get_extension() != "tres":
			continue
		var written := load("res://data/features".path_join(file)) as Feature
		assert_dict(_feature_values(Fixtures.feature(written.id))).is_equal(_feature_values(written))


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
		"armor_class": definition.armor_class if definition.is_monster else 0,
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
		"is_monster": definition.is_monster,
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
	return values


func _ids(weapons: Array[WeaponDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for weapon in weapons:
		ids.append(weapon.id)
	return ids
