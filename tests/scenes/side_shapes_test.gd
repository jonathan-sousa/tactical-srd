## Formes qui disent ce que la couleur disait avant le filtre 1-bit : la
## marque d'un camp (anneau lisse ou dentelé) et le cadre en dents de scie
## d'une case menacée.
extends GdUnitTestSuite


func test_an_ally_mark_is_a_smooth_ellipse() -> void:
	var points := TokenView.side_mark(Vector2(10, 20), 12.0, 0.5, false, 8, 3.0)
	assert_int(points.size()).is_equal(17)
	for point in points:
		# Sur l'ellipse de demi-axes 12 et 6 : (x / 12)² + (y / 6)² = 1.
		var relative := point - Vector2(10, 20)
		assert_float(pow(relative.x / 12.0, 2) + pow(relative.y / 6.0, 2)).is_equal_approx(1.0, 0.001)
	assert_vector(points[0]).is_equal(points[points.size() - 1])


func test_an_enemy_mark_has_teeth_of_the_same_depth() -> void:
	var smooth := TokenView.side_mark(Vector2.ZERO, 12.0, 0.5, false, 8, 3.0)
	var teeth := TokenView.side_mark(Vector2.ZERO, 12.0, 0.5, true, 8, 3.0)
	for i in teeth.size():
		var depth := teeth[i].distance_to(smooth[i])
		assert_float(depth).is_equal_approx(3.0 if i % 2 == 1 else 0.0, 0.001)


func test_a_threatened_cell_has_a_sawtooth_frame_pointing_inward() -> void:
	var rect := Rect2(0, 0, 64, 64)
	var points := BoardView.sawtooth(rect, 8.0)
	# Huit dents par côté, deux points par dent, plus le point de départ.
	assert_int(points.size()).is_equal(4 * 8 * 2 + 1)
	assert_vector(points[0]).is_equal(points[points.size() - 1])
	for i in points.size():
		var point := points[i]
		if i % 2 == 1:
			# Une pointe : à l'intérieur, à une demi-dent du bord.
			assert_bool(rect.grow(-3.9).has_point(point)).is_true()
		else:
			# Un creux : sur le bord.
			assert_bool(rect.grow(0.1).has_point(point) and not rect.grow(-0.1).has_point(point)).is_true()


func test_the_sides_take_their_colors_only_in_color() -> void:
	Art.set_color(true)
	assert_object(TokenView.side_color(false)).is_equal(TokenView.ALLY_FOOTING_COLOR)
	assert_object(TokenView.side_color(true)).is_equal(TokenView.ENEMY_FOOTING_COLOR)
	Art.set_color(false)
	assert_object(TokenView.side_color(true)).is_equal(Palette.INK)
	Art.set_color(true)
