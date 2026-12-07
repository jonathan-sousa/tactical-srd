## Test de fumée du J0 : vérifie que la configuration du projet est celle
## du brief. Si ce test passe en ligne de commande, la chaîne de test marche.
##
## Note gdUnit4 : une suite de tests hérite de GdUnitTestSuite, et chaque
## fonction dont le nom commence par `test_` est un cas de test (comme les
## méthodes `test_*` de Minitest).
extends GdUnitTestSuite


func test_project_name() -> void:
	assert_str(ProjectSettings.get_setting("application/config/name")).is_equal("Projet Phénix")


func test_base_resolution_is_1280x720() -> void:
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_width")).is_equal(1280)
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_height")).is_equal(720)


## L'image se calcule à 1280×720 et s'agrandit d'un nombre entier de fois,
## sans lissage : le 1-bit tramé reste net (voir docs/maquettes/).
func test_stretch_settings() -> void:
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("viewport")
	assert_str(ProjectSettings.get_setting("display/window/stretch/scale_mode")).is_equal("integer")
	assert_str(ProjectSettings.get_setting("display/window/stretch/aspect")).is_equal("keep")


func test_compatibility_renderer() -> void:
	assert_str(ProjectSettings.get_setting("rendering/renderer/rendering_method")).is_equal("gl_compatibility")


## Les avertissements de typage que AGENTS.md met en erreur : déclaration
## non typée, propriété ou méthode que le type connu ne garantit pas.
func test_typing_warnings_are_errors() -> void:
	for warning: String in ["untyped_declaration", "unsafe_property_access", "unsafe_method_access"]:
		# 2 = Error dans l'énumération des niveaux d'avertissement GDScript.
		(
			assert_int(ProjectSettings.get_setting("debug/gdscript/warnings/" + warning))
			. override_failure_message(warning)
			. is_equal(2)
		)


func test_windows_metadata_follow_the_game_version() -> void:
	# Le workflow de publication refuse sinon de publier.
	var version: String = ProjectSettings.get_setting("application/config/version")
	assert_str(version).is_not_empty()
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_str(presets).contains('application/file_version="%s.0"' % version)
	assert_str(presets).contains('application/product_version="%s.0"' % version)
