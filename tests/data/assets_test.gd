## Ressources graphiques : chacune est créditée, et les fiches s'en servent.
extends GdUnitTestSuite

const ProjectFiles := preload("res://tests/helpers/project_files.gd")

const ASSETS_DIR := "res://assets"
## Fichiers d'images, de sons et de police.
const ASSET_ENDINGS: Array[String] = [".png", ".ttf", ".ogg", ".mp3"]
const CREDITS_PATH := "res://assets/CREDITS.md"


func test_every_asset_file_is_credited() -> void:
	var credits := FileAccess.get_file_as_string(CREDITS_PATH)
	assert_str(credits).is_not_empty()
	for path in ProjectFiles.under(ASSETS_DIR, ASSET_ENDINGS):
		var relative := path.trim_prefix(ASSETS_DIR + "/")
		assert_str(credits).override_failure_message("Ressource non créditée : %s" % relative).contains(relative)


func test_each_font_ships_with_its_license() -> void:
	var export_presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_str(export_presets).contains("assets/fonts/*-OFL.txt")
	var fonts := ProjectFiles.under(ASSETS_DIR + "/fonts", [".ttf"])
	assert_int(fonts.size()).is_equal(2)
	for path in fonts:
		var license := path.get_basename() + "-OFL.txt"
		assert_bool(FileAccess.file_exists(license)).override_failure_message("Sans licence : %s" % path).is_true()
	for font_license: Array in Texts.CREDITS_FONT_LICENSES:
		assert_bool(FileAccess.file_exists(font_license[1])).is_true()


func test_every_character_has_a_sprite() -> void:
	var registry := DataRegistry.load_from()
	for id: StringName in [&"fighter_lvl1", &"rogue_lvl1", &"goblin_warrior", &"goblin_minion"]:
		assert_object(registry.character(id).sprite).override_failure_message("Sans sprite : %s" % id).is_not_null()
