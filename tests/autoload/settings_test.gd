## Options persistées dans un ConfigFile, indépendamment de la sauvegarde.
extends GdUnitTestSuite

const SettingsScript := preload("res://autoload/settings.gd")
const TEST_PATH := "user://test_settings.cfg"

var _settings: SettingsScript


func before_test() -> void:
	_cleanup()
	_settings = auto_free(SettingsScript.new())
	_settings.path = TEST_PATH


func after_test() -> void:
	_cleanup()


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)


func test_defaults_without_file() -> void:
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal(1.0)
	assert_bool(_settings.fullscreen).is_false()
	assert_bool(_settings.large_text).is_false()


func test_round_trip() -> void:
	_settings.master_volume = 0.4
	_settings.fullscreen = true
	_settings.large_text = true
	assert_int(_settings.save_settings()).is_equal(OK)

	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = TEST_PATH
	other.load_settings()
	assert_float(other.master_volume).is_equal_approx(0.4, 0.001)
	assert_bool(other.fullscreen).is_true()
	assert_bool(other.large_text).is_true()


func test_invalid_values_fall_back_to_defaults() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('[audio]\nmaster_volume="fort"\n[display]\nfullscreen=12\n')
	file.close()
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal(1.0)
	assert_bool(_settings.fullscreen).is_false()


func test_volume_is_clamped() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[audio]\nmaster_volume=7.5\n")
	file.close()
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal(1.0)


func test_volume_to_decibels() -> void:
	assert_float(SettingsScript.volume_to_db(1.0)).is_equal_approx(0.0, 0.001)
	assert_float(SettingsScript.volume_to_db(0.0)).is_less(-60.0)


func test_large_text_is_announced_and_picks_the_bigger_size() -> void:
	var announced: Array[bool] = []
	_settings.large_text_changed.connect(func(enabled: bool) -> void: announced.append(enabled))
	assert_int(_settings.font_size(15, 19)).is_equal(15)
	_settings.set_large_text(true)
	assert_array(announced).contains_exactly([true])
	assert_int(_settings.font_size(15, 19)).is_equal(19)


func test_music_and_effects_volumes_round_trip() -> void:
	_settings.music_volume = 0.3
	_settings.effects_volume = 0.7
	assert_int(_settings.save_settings()).is_equal(OK)
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = TEST_PATH
	other.load_settings()
	assert_float(other.music_volume).is_equal_approx(0.3, 0.001)
	assert_float(other.effects_volume).is_equal_approx(0.7, 0.001)


func test_file_from_before_the_music_volume_keeps_its_master_volume() -> void:
	# Fichier de la v1 : seulement le volume général.
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[audio]\nmaster_volume=0.5\n[display]\nfullscreen=false\n")
	file.close()
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal_approx(0.5, 0.001)
	assert_float(_settings.music_volume).is_equal(1.0)
	assert_float(_settings.effects_volume).is_equal(1.0)


func test_volumes_are_applied_to_their_bus() -> void:
	var saved_music: float = Settings.music_volume
	_settings.music_volume = 0.5
	_settings.effects_volume = 0.0
	_settings.apply_volume()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))).is_equal_approx(
		linear_to_db(0.5), 0.01
	)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects"))).is_true()
	# Remet les volumes du jeu.
	Settings.music_volume = saved_music
	Settings.apply_volume()


func test_the_removed_exact_enemy_hit_points_option_is_ignored_then_dropped() -> void:
	# Fichier d'avant Étudier : l'option « PV ennemis exacts » est ignorée,
	# le reste est lu, et elle disparaît à la prochaine écriture.
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[display]\nlarge_text=true\n\n[gameplay]\nexact_enemy_hp=true\n")
	file.close()
	_settings.load_settings()
	assert_bool(_settings.large_text).is_true()
	_settings.save_settings()
	var config := ConfigFile.new()
	config.load(TEST_PATH)
	assert_bool(config.has_section("gameplay")).is_false()


func test_combat_choices_ask_by_default() -> void:
	_settings.load_settings()
	for key: String in SettingsScript.CHOICE_KEYS:
		assert_int(_settings.choice(key)).is_equal(SettingsScript.Choice.ASK)
	assert_int(_settings.inspiration_offer).is_equal(CombatState.InspirationOffer.ON_FAILURE)


func test_combat_choices_round_trip() -> void:
	_settings.set_choice(SettingsScript.HALFLING_LUCK, SettingsScript.Choice.ALWAYS)
	_settings.set_choice(SettingsScript.OPPORTUNITY_ATTACK, SettingsScript.Choice.NEVER)
	_settings.set_inspiration_offer(CombatState.InspirationOffer.ON_EVERY_DIE)
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = TEST_PATH
	other.load_settings()
	assert_int(other.choice(SettingsScript.HALFLING_LUCK)).is_equal(SettingsScript.Choice.ALWAYS)
	assert_int(other.choice(SettingsScript.OPPORTUNITY_ATTACK)).is_equal(SettingsScript.Choice.NEVER)
	assert_int(other.choice(SettingsScript.SAVAGE_ATTACKER)).is_equal(SettingsScript.Choice.ASK)
	assert_int(other.inspiration_offer).is_equal(CombatState.InspirationOffer.ON_EVERY_DIE)


func test_invalid_combat_choice_falls_back_to_ask() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string('[choices]\nhalfling_luck=9\nheroic_inspiration="souvent"\n')
	file.close()
	_settings.load_settings()
	assert_int(_settings.choice(SettingsScript.HALFLING_LUCK)).is_equal(SettingsScript.Choice.ASK)
	assert_int(_settings.inspiration_offer).is_equal(CombatState.InspirationOffer.ON_FAILURE)


func test_combat_speed_defaults_to_normal_twice_as_slow_as_fast() -> void:
	_settings.load_settings()
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.NORMAL)
	assert_float(_settings.pace()).is_equal(2.0)
	assert_bool(_settings.is_step_by_step()).is_false()


func test_combat_speed_round_trip() -> void:
	_settings.set_combat_speed(SettingsScript.CombatSpeed.STEP)
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = TEST_PATH
	other.load_settings()
	assert_int(other.combat_speed).is_equal(SettingsScript.CombatSpeed.STEP)
	assert_bool(other.is_step_by_step()).is_true()
	# Pas à pas : les animations gardent l'allure normale.
	assert_float(other.pace()).is_equal(2.0)


func test_each_speed_has_its_pace() -> void:
	_settings.combat_speed = SettingsScript.CombatSpeed.FAST
	assert_float(_settings.pace()).is_equal(1.0)
	_settings.combat_speed = SettingsScript.CombatSpeed.SLOW
	assert_float(_settings.pace()).is_equal(3.0)


func test_invalid_combat_speed_falls_back_to_normal() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[display]\ncombat_speed=9\n")
	file.close()
	_settings.load_settings()
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.NORMAL)
