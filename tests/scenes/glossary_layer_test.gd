## Glossaire au survol : la chaîne de bulles s'ouvre, se prolonge et se
## referme selon la souris.
extends GdUnitTestSuite

const SCREEN_WORD := Rect2(100, 100, 40, 20)


func before_test() -> void:
	var entries: Array[GlossaryEntryDef] = [
		_entry(&"advantage", ["avantage"], "Deux d20, le plus haut ; voir désavantage."),
		_entry(&"disadvantage", ["désavantage"], "Deux d20, le plus bas ; voir avantage et d20."),
		_entry(&"d20", ["d20"], "Le dé du jeu ; voir avantage."),
	]
	GlossaryLayer.set_glossary(Glossary.new(entries))
	GlossaryLayer.open_delay = 0.0
	GlossaryLayer.close_delay = 0.0
	GlossaryLayer.pointer_override = SCREEN_WORD.get_center()


func after_test() -> void:
	GlossaryLayer.close_all()
	GlossaryLayer.open_delay = GlossaryLayer.OPEN_DELAY
	GlossaryLayer.close_delay = GlossaryLayer.CLOSE_DELAY
	GlossaryLayer.pointer_override = Vector2.INF
	GlossaryLayer.set_glossary(null)
	await get_tree().process_frame


func _entry(id: StringName, forms: PackedStringArray, description: String) -> GlossaryEntryDef:
	var entry := GlossaryEntryDef.new()
	entry.id = id
	entry.display_name = str(id)
	entry.forms = forms
	entry.description = description
	return entry


func _frames(count: int = 2) -> void:
	for i in count:
		await get_tree().process_frame


## Survole un mot de la bulle `level` : la souris s'y pose, puis le lien.
func _hover_in_bubble(level: int, id: StringName) -> void:
	var rect := GlossaryLayer.bubble(level).get_global_rect()
	GlossaryLayer.pointer_override = rect.get_center()
	GlossaryLayer.hover(id, level + 1, Rect2(rect.position.x, rect.get_center().y, rect.size.x, 1))
	await _frames()


func test_hovering_a_word_opens_its_bubble_beside_it() -> void:
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames()
	assert_array(GlossaryLayer.open_ids()).is_equal([&"advantage"])
	var bubble := GlossaryLayer.bubble(0)
	assert_float(bubble.position.x).is_greater_equal(SCREEN_WORD.end.x)
	# Sa définition est liée, sauf vers elle-même.
	assert_str(bubble.body_label.text).contains("[url=disadvantage]")
	assert_str(bubble.body_label.text).not_contains("[url=advantage]")


func test_a_word_of_a_bubble_opens_the_next_one() -> void:
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames()
	await _hover_in_bubble(0, &"disadvantage")
	await _hover_in_bubble(1, &"d20")
	assert_array(GlossaryLayer.open_ids()).is_equal([&"advantage", &"disadvantage", &"d20"])
	# Chacune à côté de sa mère, sans la couvrir.
	var first := GlossaryLayer.bubble(0).get_global_rect()
	var second := GlossaryLayer.bubble(1).get_global_rect()
	assert_bool(first.intersects(second)).is_false()


func test_leaving_the_chain_closes_it() -> void:
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames()
	await _hover_in_bubble(0, &"disadvantage")
	GlossaryLayer.unhover()
	GlossaryLayer.pointer_override = Vector2(1200, 700)
	await _frames()
	assert_bool(GlossaryLayer.is_open()).is_false()


func test_going_back_to_the_first_bubble_closes_the_deeper_ones() -> void:
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames()
	await _hover_in_bubble(0, &"disadvantage")
	await _hover_in_bubble(1, &"d20")
	GlossaryLayer.unhover()
	GlossaryLayer.pointer_override = GlossaryLayer.bubble(0).get_global_rect().get_center()
	await _frames()
	assert_array(GlossaryLayer.open_ids()).is_equal([&"advantage"])


func test_the_bubble_waits_for_the_open_delay() -> void:
	GlossaryLayer.open_delay = 10.0
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames()
	assert_bool(GlossaryLayer.is_open()).is_false()


func test_a_screen_word_keeps_its_bubble_while_hovered() -> void:
	GlossaryLayer.hover(&"advantage", 0, SCREEN_WORD)
	await _frames(4)
	assert_array(GlossaryLayer.open_ids()).is_equal([&"advantage"])
