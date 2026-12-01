## Icônes de la barre de commandes : chaque action, option et arme en a une.
extends GdUnitTestSuite

const WEAPONS_DIR := "res://data/weapons"


func test_every_action_has_an_icon() -> void:
	for id: StringName in Texts.ACTION_NAMES:
		assert_bool(Icons.has_icon(id)).override_failure_message("Action sans icône : %s" % id).is_true()


func test_every_unarmed_option_has_an_icon() -> void:
	for id: StringName in [WeaponDef.UNARMED_STRIKE, UnarmedStrikeAction.GRAPPLE_ID, UnarmedStrikeAction.SHOVE_ID]:
		assert_bool(Icons.has_icon(id)).override_failure_message("Option sans icône : %s" % id).is_true()


func test_every_weapon_has_an_icon() -> void:
	for file in DirAccess.get_files_at(WEAPONS_DIR):
		if file.get_extension() != "tres":
			continue
		var weapon := load(WEAPONS_DIR.path_join(file)) as WeaponDef
		assert_bool(Icons.has_icon(weapon.id)).override_failure_message("Arme sans icône : %s" % weapon.id).is_true()


func test_icons_are_32_pixel_tiles_inside_the_sheet() -> void:
	var sheet_width := Icons.SHEET.get_width()
	assert_int(Icons.SHEET.get_height()).is_equal(Icons.SIZE)
	for id: StringName in Icons.INDEX:
		var icon := Icons.of(id)
		assert_vector(icon.get_size()).is_equal(Vector2(Icons.SIZE, Icons.SIZE))
		assert_int(Icons.INDEX[id]).is_less(sheet_width / Icons.SIZE)


func test_each_icon_has_its_own_tile() -> void:
	var seen: Dictionary[int, StringName] = {}
	for id: StringName in Icons.INDEX:
		var index := Icons.INDEX[id]
		(
			assert_bool(seen.has(index))
			. override_failure_message("%s et %s partagent une tuile" % [id, seen.get(index)])
			. is_false()
		)
		seen[index] = id
