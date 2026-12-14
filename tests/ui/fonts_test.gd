## Polices : les textes enrichis (bulles, fiches, journal) sont en Pixel
## Operator, à vraies minuscules ; leur gras et le texte court restent en
## Silkscreen.
extends GdUnitTestSuite


func test_rich_texts_use_the_body_font_and_bold_stays_silkscreen() -> void:
	var theme: Theme = load("res://ui/theme.tres")
	assert_object(theme.get_font(&"normal_font", &"RichTextLabel")).is_same(Fonts.BODY)
	assert_object(theme.get_font(&"bold_font", &"RichTextLabel")).is_same(Fonts.TEXT)
	assert_object(theme.default_font).is_same(Fonts.TEXT)
	# Le texte du récit (dialogues) aussi.
	assert_object(theme.get_font(&"font", &"StoryLabel")).is_same(Fonts.BODY)


func test_prepare_draws_the_body_font_at_16() -> void:
	Fonts.prepare()
	assert_int(Fonts.BODY.fixed_size).is_equal(16)
	assert_int(Fonts.TEXT.fixed_size).is_equal(8)
	assert_int(Fonts.BODY.fixed_size_scale_mode).is_equal(TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY)
