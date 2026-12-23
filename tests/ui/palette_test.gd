## Palettes de l'écran (option Palette) : chacune a son nom et deux
## couleurs bien distinctes ; le filtre et les fenêtres prennent celle qui
## est choisie.
extends GdUnitTestSuite

## Écart de luminance minimal entre le fond et l'encre d'une palette.
const MIN_CONTRAST := 0.5


func after_test() -> void:
	ScreenFilter.apply_palette(Settings.palette)


func test_every_palette_has_a_name_and_two_distinct_colors() -> void:
	assert_array(Texts.PALETTE_NAMES.keys()).contains_exactly(Palette.SCREENS.keys())
	for id: StringName in Palette.SCREENS:
		var colors := Palette.screen(id)
		assert_int(colors.size()).is_equal(2)
		var contrast := absf(colors[1].get_luminance() - colors[0].get_luminance())
		assert_float(contrast).override_failure_message("Palette peu contrastée : %s" % id).is_greater(MIN_CONTRAST)


## La première palette, celle par défaut, est Couleur : les tons du dessin,
## sans filtre.
func test_the_default_palette_is_the_drawing_one() -> void:
	assert_str(String(Palette.SCREENS.keys()[0])).is_equal(String(Palette.COLOR))
	assert_bool(Palette.is_color("")).is_true()
	assert_bool(Palette.is_color("inconnue")).is_true()
	assert_bool(Palette.is_color("cream")).is_false()
	assert_array(Palette.screen("")).is_equal(PackedColorArray([Palette.PAPER, Palette.INK]))
	assert_array(Palette.screen("inconnue")).is_equal(Palette.screen(""))
	assert_array(Palette.screen("amber")).is_equal(PackedColorArray(Palette.SCREENS[&"amber"]))


func test_the_filter_takes_the_chosen_palette() -> void:
	ScreenFilter.apply_palette("paper")
	assert_array(ScreenFilter.colors()).is_equal(Palette.screen("paper"))
	assert_bool(ScreenFilter.is_filtering()).is_true()
	assert_bool(Art.color).is_false()
	ScreenFilter.apply_palette("inconnue")
	assert_array(ScreenFilter.colors()).is_equal(Palette.screen(""))


## Couleur : pas de filtre, les dessins en couleur, et les fenêtres gardent
## les couleurs du thème.
func test_the_color_palette_lifts_the_filter() -> void:
	ScreenFilter.apply_palette("color")
	assert_bool(ScreenFilter.is_filtering()).is_false()
	assert_bool(Art.color).is_true()
	var source := ThemeDB.get_project_theme()
	assert_that(ScreenFilter.window_theme.get_color(&"font_color", &"Label")).is_equal(
		source.get_color(&"font_color", &"Label")
	)


## Couleur : les cadres du thème passent à l'or brun, les titres à l'or ;
## une palette en deux tons rend le thème d'origine, à l'encre.
func test_the_color_palette_warms_the_frames() -> void:
	var project := ThemeDB.get_project_theme()
	ScreenFilter.apply_palette("color")
	var button := project.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	assert_that(button.border_color).is_equal(Palette.FRAME)
	assert_that(button.bg_color).is_equal(Palette.PAPER)
	var hover := project.get_stylebox(&"hover", &"Button") as StyleBoxFlat
	assert_that(hover.bg_color).is_equal(Palette.FRAME)
	assert_that(project.get_color(&"font_color", &"TitleLabel")).is_equal(Palette.GOLD)
	assert_that(project.get_color(&"font_color", &"Label")).is_equal(Palette.INK)
	assert_that(Palette.frame()).is_equal(Palette.FRAME)
	ScreenFilter.apply_palette("cream")
	button = project.get_stylebox(&"normal", &"Button") as StyleBoxFlat
	assert_that(button.border_color).is_equal(Palette.INK)
	assert_that(project.get_color(&"font_color", &"TitleLabel")).is_equal(Palette.INK)
	assert_that(Palette.frame()).is_equal(Palette.INK)


## Les fenêtres échappent au filtre : leurs couleurs sont celles de la
## palette, le clair devenant l'encre et le sombre le fond. Les bulles
## dessinées dans l'écran gardent le clair sur sombre, que le filtre traduit.
func test_windows_take_the_palette_colors() -> void:
	ScreenFilter.apply_palette("amber")
	var paper := Palette.screen("amber")[0]
	var ink := Palette.screen("amber")[1]
	var project := ThemeDB.get_project_theme()
	assert_that(project.get_color(&"font_color", &"TooltipLabel")).is_equal(ink)
	assert_that((project.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat).bg_color).is_equal(paper)
	assert_that(project.get_color(&"font_color", &"PopupMenu")).is_equal(ink)
	assert_that((project.get_stylebox(&"hover", &"PopupMenu") as StyleBoxFlat).bg_color).is_equal(ink)
	assert_that(ScreenFilter.window_theme.get_color(&"font_color", &"Label")).is_equal(ink)
	var dialog_panel := ScreenFilter.window_theme.get_stylebox(&"panel", &"AcceptDialog") as StyleBoxFlat
	assert_that(dialog_panel.bg_color).is_equal(paper)
	var mark := project.get_icon(&"radio_checked", &"PopupMenu").get_image()
	var pixel := mark.get_pixel(8, 8)
	var expected := Vector4(ink.r, ink.g, ink.b, ink.a)
	assert_vector(Vector4(pixel.r, pixel.g, pixel.b, pixel.a)).is_equal_approx(expected, Vector4.ONE * 0.01)
	var cross := ScreenFilter.window_theme.get_icon(&"close", &"Window").get_image()
	assert_vector(Vector4(cross.get_pixel(8, 8).r, cross.get_pixel(8, 8).g, 0, 0)).is_equal_approx(
		Vector4(ink.r, ink.g, 0, 0), Vector4.ONE * 0.01
	)
	assert_that((project.get_stylebox(&"panel", &"Bubble") as StyleBoxFlat).bg_color).is_equal(Palette.PAPER)
	assert_that(project.get_color(&"font_color", &"Label")).is_equal(Palette.INK)


func test_recolor_keeps_alpha_and_mixes_the_greys() -> void:
	var colors := PackedColorArray([Color.BLACK, Color.WHITE])
	assert_that(ScreenFilter.recolor(Palette.INK, colors)).is_equal(Color.WHITE)
	assert_that(ScreenFilter.recolor(Color(Palette.PAPER, 0.5), colors)).is_equal(Color(0, 0, 0, 0.5))
	var grey := ScreenFilter.recolor(Color(0.45, 0.45, 0.45), colors)
	assert_float(grey.r).is_between(0.1, 0.9)


## Une fenêtre (liste déroulante, boîte de dialogue, infobulle) dessine sans
## lissage, comme l'écran : sinon son texte est flou.
func test_windows_draw_without_smoothing() -> void:
	var picker: OptionButton = auto_free(OptionButton.new())
	add_child(picker)
	assert_int(picker.get_popup().canvas_item_default_texture_filter).is_equal(
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)


## Ticket #188 : coché, un interrupteur (Texte agrandi) prenait le fond plein
## des boutons enfoncés, avec un texte de la même encre : un bandeau sans
## libellé, sur les palettes en deux tons. Dans chaque état, le texte se
## détache de son fond. (Le thème source est en encre claire sur fond
## sombre ; le filtre des deux tons n'en garde que la luminance.)
func test_a_switch_keeps_its_label_in_every_state() -> void:
	ScreenFilter.apply_palette("paper")
	var switch := CheckButton.new()
	add_child(switch)
	var states := {
		&"normal": &"font_color",
		&"pressed": &"font_pressed_color",
		&"hover": &"font_hover_color",
		&"hover_pressed": &"font_hover_pressed_color",
	}
	for state: StringName in states:
		var back := (switch.get_theme_stylebox(state) as StyleBoxFlat).bg_color
		var text := switch.get_theme_color(states[state])
		(
			assert_float(absf(text.get_luminance() - back.get_luminance()))
			. override_failure_message("Interrupteur illisible : %s" % state)
			. is_greater(MIN_CONTRAST)
		)
	switch.free()
