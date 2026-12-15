## Options persistées dans un ConfigFile, indépendamment de la sauvegarde.
extends GdUnitTestSuite

const SettingsScript := preload("res://autoload/settings.gd")
const TestFiles := preload("res://tests/helpers/test_files.gd")
## Réglages de référence (voir tests/fixtures/settings/README.md).
const SETTINGS_1_8_0 := "res://tests/fixtures/settings/settings-1.8.0.cfg"
const SETTINGS_1_9_0 := "res://tests/fixtures/settings/settings-1.9.0.cfg"
const TRAPPED := "res://tests/fixtures/settings/trapped.cfg"
## Script que demande le fichier piégé : il ne doit jamais s'exécuter.
## Chemin du script piégé, tel que l'écrit le fichier TRAPPED.
const TRAPPED_SCRIPT_PATH := "user://test_settings_trap.gd"
const TRAP_SCRIPT := 'extends RefCounted\n\n\nfunc _init() -> void:\n\tEngine.set_meta(&"settings_trap_ran", true)\n'

var _settings: SettingsScript
var _path := TestFiles.user_path("settings.cfg")
var _trap_script_path := TestFiles.user_path("settings_trap.gd")


func before_test() -> void:
	_cleanup()
	_settings = auto_free(SettingsScript.new())
	_settings.path = _path


func after_test() -> void:
	_cleanup()
	# Une instance de test peut avoir réglé les bus audio : ceux du jeu.
	Settings.apply_volume()


func _cleanup() -> void:
	for file_path: String in [_path, _path + ".tmp", _trap_script_path]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	Engine.remove_meta(&"settings_trap_ran")


func _write(text: String) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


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
	other.path = _path
	other.load_settings()
	assert_float(other.master_volume).is_equal_approx(0.4, 0.001)
	assert_bool(other.fullscreen).is_true()
	assert_bool(other.large_text).is_true()


func test_invalid_values_fall_back_to_defaults() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string('[audio]\nmaster_volume="fort"\n[display]\nfullscreen=12\n')
	file.close()
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal(1.0)
	assert_bool(_settings.fullscreen).is_false()


## Réglages écrits par la 1.8.0 : chaque option relue telle quelle.
func test_settings_written_by_1_8_0_are_read() -> void:
	_write(FileAccess.get_file_as_string(SETTINGS_1_8_0))
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(_settings.music_volume).is_equal_approx(0.05, 0.001)
	assert_float(_settings.effects_volume).is_equal(0.0)
	assert_bool(_settings.fullscreen).is_true()
	assert_bool(_settings.large_text).is_true()
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.STEP)
	# L'attaque d'opportunité demandait : le jeu continue de demander.
	assert_bool(_settings.automatic_choices).is_false()


## Réglages écrits par la 1.9.0 (version 2 du fichier) : chaque option
## relue telle quelle.
func test_settings_written_by_1_9_0_are_read() -> void:
	_write(FileAccess.get_file_as_string(SETTINGS_1_9_0))
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(_settings.music_volume).is_equal_approx(0.05, 0.001)
	assert_float(_settings.effects_volume).is_equal(0.0)
	assert_bool(_settings.fullscreen).is_true()
	assert_bool(_settings.large_text).is_true()
	assert_str(_settings.palette).is_equal("amber")
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.STEP)
	assert_bool(_settings.automatic_choices).is_true()


## Migration de la version 1 : le jeu décide pour le joueur seulement si
## aucun choix ne demandait.
func test_version_1_choices_become_one_setting() -> void:
	var never_asked := "[choices]\nhalfling_luck=1\nsavage_attacker=2\nopportunity_attack=2\nheroic_inspiration=2\n"
	_write(never_asked)
	_settings.load_settings()
	assert_bool(_settings.automatic_choices).is_true()
	for asked: String in [
		never_asked.replace("halfling_luck=1", "halfling_luck=0"),
		never_asked.replace("opportunity_attack=2", "opportunity_attack=0"),
		never_asked.replace("heroic_inspiration=2", "heroic_inspiration=0"),
		never_asked.replace("savage_attacker=2", 'savage_attacker="oui"'),
		"[choices]\n",
	]:
		_write(asked)
		_settings.load_settings()
		assert_bool(_settings.automatic_choices).override_failure_message(asked).is_false()


## Le fichier réécrit porte sa version et perd les anciens réglages.
func test_a_migrated_file_is_written_in_the_new_version() -> void:
	_write(FileAccess.get_file_as_string(SETTINGS_1_8_0))
	_settings.load_settings()
	assert_int(_settings.save_settings()).is_equal(OK)
	var config := ConfigFile.new()
	config.load(_path)
	assert_int(config.get_value("settings", "version")).is_equal(SettingsScript.VERSION)
	assert_bool(config.has_section_key("choices", "halfling_luck")).is_false()
	assert_bool(config.get_value("choices", "automatic")).is_false()


## Un fichier qui demande un objet (ici, porteur d'un script de user://)
## n'est pas lu du tout : le script ne s'exécute pas, et chaque option garde
## sa valeur par défaut, même celles qui étaient bien écrites.
func test_a_trapped_file_runs_nothing_and_is_ignored() -> void:
	var script := FileAccess.open(_trap_script_path, FileAccess.WRITE)
	script.store_string(TRAP_SCRIPT)
	script.close()
	_write(FileAccess.get_file_as_string(TRAPPED).replace(TRAPPED_SCRIPT_PATH, _trap_script_path))
	_settings.load_settings()
	assert_bool(Engine.has_meta(&"settings_trap_ran")).is_false()
	assert_float(_settings.master_volume).is_equal(1.0)
	assert_bool(_settings.fullscreen).is_false()


## Seuls les nombres, booléens et chaînes simples sont acceptés.
func test_a_file_with_anything_but_plain_values_is_ignored() -> void:
	for value: String in ["Vector2(1, 2)", "[0.5]", "{}", "null", "nan", '"a\\"b"', "0.5 0.5"]:
		_write("[audio]\nmaster_volume=0.5\nmusic_volume=%s\n" % value)
		_settings.load_settings()
		assert_float(_settings.master_volume).override_failure_message("Accepté : %s" % value).is_equal(1.0)


func test_settings_are_written_through_a_temporary_file() -> void:
	_settings.master_volume = 0.4
	assert_int(_settings.save_settings()).is_equal(OK)
	_settings.master_volume = 0.6
	assert_int(_settings.save_settings()).is_equal(OK)
	assert_bool(FileAccess.file_exists(_path + ".tmp")).is_false()
	var config := ConfigFile.new()
	assert_int(config.parse(FileAccess.get_file_as_string(_path))).is_equal(OK)
	assert_float(config.get_value("audio", "master_volume")).is_equal_approx(0.6, 0.001)


func test_volume_is_clamped() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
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
	other.path = _path
	other.load_settings()
	assert_float(other.music_volume).is_equal_approx(0.3, 0.001)
	assert_float(other.effects_volume).is_equal_approx(0.7, 0.001)


func test_file_from_before_the_music_volume_keeps_its_master_volume() -> void:
	# Fichier de la v1 : seulement le volume général.
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("[audio]\nmaster_volume=0.5\n[display]\nfullscreen=false\n")
	file.close()
	_settings.load_settings()
	assert_float(_settings.master_volume).is_equal_approx(0.5, 0.001)
	assert_float(_settings.music_volume).is_equal(1.0)
	assert_float(_settings.effects_volume).is_equal(1.0)


func test_volumes_are_applied_to_their_bus() -> void:
	_settings.music_volume = 0.5
	_settings.effects_volume = 0.0
	_settings.apply_volume()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))).is_equal_approx(
		linear_to_db(0.5), 0.01
	)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects"))).is_true()


func test_the_removed_exact_enemy_hit_points_option_is_ignored_then_dropped() -> void:
	# Fichier d'avant Étudier : l'option « PV ennemis exacts » est ignorée,
	# le reste est lu, et elle disparaît à la prochaine écriture.
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("[display]\nlarge_text=true\n\n[gameplay]\nexact_enemy_hp=true\n")
	file.close()
	_settings.load_settings()
	assert_bool(_settings.large_text).is_true()
	_settings.save_settings()
	var config := ConfigFile.new()
	config.load(_path)
	assert_bool(config.has_section("gameplay")).is_false()


func test_combat_choices_ask_by_default() -> void:
	_settings.load_settings()
	assert_bool(_settings.automatic_choices).is_false()


func test_combat_choices_round_trip() -> void:
	_settings.set_automatic_choices(true)
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = _path
	other.load_settings()
	assert_bool(other.automatic_choices).is_true()


## « Remplir l'écran », retirée avant d'être publiée : un fichier qui la
## porte se lit, et la clé disparaît à la prochaine écriture.
func test_the_removed_fill_screen_key_is_ignored() -> void:
	_write("[settings]\nversion=2\n[display]\nfill_screen=true\nlarge_text=true\n")
	_settings.load_settings()
	assert_bool(_settings.large_text).is_true()
	_settings.save_settings()
	var config := ConfigFile.new()
	config.load(_path)
	assert_bool(config.has_section_key("display", "fill_screen")).is_false()


## L'image remplit l'écran à l'échelle 1 : un pixel du jeu par pixel de
## l'écran ; une fenêtre plus petite garde 1280×720.
func test_the_game_fills_the_window_at_scale_1() -> void:
	for case: Array in [
		[Vector2i(1920, 1080), Vector2i(1920, 1080)],
		[Vector2i(3024, 1964), Vector2i(3024, 1964)],
		[Vector2i(2560, 1440), Vector2i(2560, 1440)],
		[Vector2i(1280, 720), Vector2i(1280, 720)],
		[Vector2i(1000, 600), Vector2i(1280, 720)],
		[Vector2i(1200, 900), Vector2i(1280, 900)],
	]:
		var window: Vector2i = case[0]
		var expected: Vector2i = case[1]
		assert_that(SettingsScript.content_size_for(window)).override_failure_message(str(window)).is_equal(expected)


func test_invalid_combat_choice_falls_back_to_ask() -> void:
	_write('[settings]\nversion=2\n[choices]\nautomatic="oui"\n')
	_settings.load_settings()
	assert_bool(_settings.automatic_choices).is_false()


## « Remplir l'écran » change l'agrandissement de la fenêtre du jeu.
func test_combat_speed_defaults_to_normal_twice_as_slow_as_fast() -> void:
	_settings.load_settings()
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.NORMAL)
	assert_float(_settings.pace()).is_equal(2.0)
	assert_bool(_settings.is_step_by_step()).is_false()


func test_combat_speed_round_trip() -> void:
	_settings.set_combat_speed(SettingsScript.CombatSpeed.STEP)
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = _path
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
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("[display]\ncombat_speed=9\n")
	file.close()
	_settings.load_settings()
	assert_int(_settings.combat_speed).is_equal(SettingsScript.CombatSpeed.NORMAL)


func test_palette_is_the_default_one_without_file() -> void:
	_settings.load_settings()
	assert_str(_settings.palette).is_empty()


func test_palette_round_trip_and_is_announced() -> void:
	var announced: Array[String] = []
	_settings.palette_changed.connect(func(id: String) -> void: announced.append(id))
	_settings.set_palette("paper")
	assert_array(announced).contains_exactly(["paper"])
	var other: SettingsScript = auto_free(SettingsScript.new())
	other.path = _path
	other.load_settings()
	assert_str(other.palette).is_equal("paper")


## Une palette qui n'est pas une chaîne est ignorée ; une chaîne inconnue est
## gardée, et la présentation prend alors la palette par défaut
## (tests/ui/palette_test.gd).
func test_invalid_palette_falls_back_to_default() -> void:
	_write("[settings]\nversion=2\n[display]\npalette=3\n")
	_settings.load_settings()
	assert_str(_settings.palette).is_empty()
