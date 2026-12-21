## Capacités de data/features : une par identifiant des règles, avec un nom,
## une description et des paramètres valides.
extends GdUnitTestSuite

const FEATURES_DIR := "res://data/features"


func _features() -> Array[Feature]:
	var found: Array[Feature] = []
	for file in DirAccess.get_files_at(FEATURES_DIR):
		if file.get_extension() == "tres":
			found.append(load(FEATURES_DIR.path_join(file)) as Feature)
	return found


func test_each_file_is_a_feature_named_after_its_id() -> void:
	var count := 0
	for file in DirAccess.get_files_at(FEATURES_DIR):
		if file.get_extension() != "tres":
			continue
		count += 1
		var feature := load(FEATURES_DIR.path_join(file)) as Feature
		assert_object(feature).override_failure_message("Pas une capacité : %s" % file).is_not_null()
		if feature != null:
			assert_str(str(feature.id)).is_equal(file.get_basename())
	assert_int(count).is_equal(30)


func test_each_rule_id_has_its_file() -> void:
	var ids: Array[StringName] = []
	for feature in _features():
		ids.append(feature.id)
	var feature_script: Script = Feature
	var constants := feature_script.get_script_constant_map()
	for key: String in constants:
		# Seuls les identifiants : une énumération ou un preload est aussi une
		# constante.
		if not constants[key] is StringName:
			continue
		(
			assert_bool(ids.has(constants[key]))
			. override_failure_message("Capacité sans fichier : %s" % constants[key])
			. is_true()
		)


func test_each_feature_has_a_name_and_a_description() -> void:
	for feature in _features():
		assert_str(feature.display_name).override_failure_message("Sans nom : %s" % feature.id).is_not_empty()
		assert_str(feature.description).override_failure_message("Sans description : %s" % feature.id).is_not_empty()


func test_uses_and_regain_are_consistent() -> void:
	for feature in _features():
		assert_int(feature.uses).is_greater_equal(0)
		assert_int(feature.short_rest_regain).is_between(0, feature.uses)


func test_dice_parameters_are_valid_dice() -> void:
	for feature in _features():
		var text := ""
		if feature is SneakAttackFeature:
			text = (feature as SneakAttackFeature).dice
		elif feature is AdvantageDamageFeature:
			text = (feature as AdvantageDamageFeature).dice
		elif feature is SecondWindFeature:
			text = (feature as SecondWindFeature).healing_dice
		elif feature is WeaponRiderFeature:
			text = (feature as WeaponRiderFeature).dice
		else:
			continue
		(
			assert_object(DiceExpression.parse(text))
			. override_failure_message("Dés invalides : %s" % feature.id)
			. is_not_null()
		)


## SRD 5.2.1 : Second Wind, deux utilisations au niveau 1, une revient au
## repos court, 1d10 + niveau ; Sneak Attack 1d6 au niveau 1 ; Inspiration
## héroïque, une seule ; Gobelin guerrier, +1d4 avec l'avantage ; Great
## Weapon Fighting, les 1 et 2 comptent comme des 3.
func test_values_match_the_srd() -> void:
	var second_wind := load(FEATURES_DIR.path_join("second_wind.tres")) as SecondWindFeature
	assert_int(second_wind.uses).is_equal(2)
	assert_int(second_wind.short_rest_regain).is_equal(1)
	assert_str(second_wind.healing_dice).is_equal("1d10")
	assert_str((load(FEATURES_DIR.path_join("sneak_attack.tres")) as SneakAttackFeature).dice).is_equal("1d6")
	var inspiration := load(FEATURES_DIR.path_join("heroic_inspiration.tres")) as Feature
	assert_int(inspiration.uses).is_equal(1)
	assert_int(inspiration.short_rest_regain).is_equal(0)
	assert_str((load(FEATURES_DIR.path_join("advantage_damage.tres")) as AdvantageDamageFeature).dice).is_equal("1d4")
	var great_weapon_fighting := (
		load(FEATURES_DIR.path_join("great_weapon_fighting.tres")) as GreatWeaponFightingFeature
	)
	assert_int(great_weapon_fighting.die_floor).is_equal(3)
