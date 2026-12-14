## Icônes du menu de commandes : chaque action, option et objet en a une ;
## chaque effet a son pictogramme.
extends GdUnitTestSuite

const ITEM_DIRS: Array[String] = ["res://data/weapons", "res://data/magic_items"]


func test_every_action_has_an_icon() -> void:
	for id: StringName in Texts.ACTION_NAMES:
		assert_bool(Icons.has_icon(id)).override_failure_message("Action sans icône : %s" % id).is_true()


func test_every_unarmed_option_has_an_icon() -> void:
	for id: StringName in [WeaponDef.UNARMED_STRIKE, UnarmedStrikeAction.GRAPPLE_ID, UnarmedStrikeAction.SHOVE_ID]:
		assert_bool(Icons.has_icon(id)).override_failure_message("Option sans icône : %s" % id).is_true()


func test_every_item_has_a_32_pixel_icon() -> void:
	var checked := 0
	for folder in ITEM_DIRS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() != "tres":
				continue
			var item := load(folder.path_join(file)) as ItemDef
			checked += 1
			assert_object(item.icon).override_failure_message("Objet sans icône : %s" % item.id).is_not_null()
			if item.icon != null:
				assert_vector(item.icon.get_size()).is_equal(Vector2(Icons.SIZE, Icons.SIZE))
	assert_int(checked).is_greater(0)


## Au sol, chaque objet a son image, sauf l'arc, que le plateau dessine.
func test_every_item_but_the_bow_has_a_ground_image() -> void:
	for folder in ITEM_DIRS:
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() != "tres":
				continue
			var item := load(folder.path_join(file)) as ItemDef
			var message := "Objet sans image au sol : %s" % item.id
			assert_bool(item.ground_icon != null or item.id == &"shortbow").override_failure_message(message).is_true()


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


func test_every_effect_has_a_pictogram() -> void:
	for id: StringName in EffectTexts.ids():
		var picto := Icons.effect(id)
		assert_object(picto).override_failure_message("Effet sans pictogramme : %s" % id).is_not_null()
		if picto != null:
			assert_vector(picto.get_size()).is_equal(Vector2(Icons.SIZE, Icons.SIZE))
	assert_object(Icons.effect(&"unknown")).is_null()
