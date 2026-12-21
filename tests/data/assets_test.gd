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
	assert_int(fonts.size()).is_equal(3)
	# Une police OFL est livrée avec sa licence (filtre d'export ci-dessus) ;
	# une police CC0 (Pixel Operator) n'y oblige pas, mais sa licence reste
	# à côté d'elle dans le dépôt.
	for path in fonts:
		var licensed := (
			FileAccess.file_exists(path.get_basename() + "-OFL.txt")
			or FileAccess.file_exists(path.get_basename() + "-CC0.txt")
		)
		assert_bool(licensed).override_failure_message("Sans licence : %s" % path).is_true()
	for font_license: Array in Texts.CREDITS_FONT_LICENSES:
		assert_bool(FileAccess.file_exists(font_license[1])).is_true()


func test_every_character_has_a_sprite() -> void:
	var registry := DataRegistry.load_from()
	for id: StringName in [&"fighter_lvl1", &"rogue_lvl1", &"goblin_warrior", &"goblin_minion"]:
		var sprite := registry.character(id).sprite
		assert_object(sprite).override_failure_message("Sans sprite : %s" % id).is_not_null()
		# Pions de 32 px, affichés ×2 dans une case de 64 : le grain de la trame.
		assert_vector(sprite.get_size()).override_failure_message(str(id)).is_equal(Vector2(32, 32))


## Chaque dessin en couleur (Art) double un dessin 1-bit : même chemin sous
## `assets/`, même taille, pour que ses tuiles tombent au même endroit.
func test_each_color_drawing_doubles_a_drawing() -> void:
	var drawings := ProjectFiles.under(Art.COLOR_ROOT.trim_suffix("/"), [".png"])
	assert_array(drawings).is_not_empty()
	for path in drawings:
		var original := Art.ROOT + path.trim_prefix(Art.COLOR_ROOT)
		assert_bool(ResourceLoader.exists(original)).override_failure_message("Sans dessin 1-bit : %s" % path).is_true()
		var size := (load(path) as Texture2D).get_size()
		assert_vector(size).override_failure_message("Taille différente : %s" % path).is_equal(
			(load(original) as Texture2D).get_size()
		)
