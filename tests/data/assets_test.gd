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
		# Le pack d'interface est crédité en bloc (`ui/*.png`).
		var name := "ui/*.png" if relative.begins_with("ui/") else relative
		assert_str(credits).override_failure_message("Ressource non créditée : %s" % relative).contains(name)


func test_font_license_ships_with_the_font() -> void:
	assert_bool(FileAccess.file_exists("res://assets/fonts/OFL.txt")).is_true()
	var export_presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_str(export_presets).contains("assets/fonts/OFL.txt")


func test_every_character_has_a_sprite() -> void:
	var registry := DataRegistry.load_from()
	for id: StringName in [&"fighter_lvl1", &"rogue_lvl1", &"goblin_warrior", &"goblin_minion"]:
		assert_object(registry.character(id).sprite).override_failure_message("Sans sprite : %s" % id).is_not_null()
