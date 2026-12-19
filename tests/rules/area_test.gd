## Zones d'effet sur la grille (Area) : règle de la demi-case, zone partant
## du bord de la case du lanceur, sans sa case.
extends GdUnitTestSuite

const ORIGIN := Vector2i(5, 5)


func _cells(shape: Area.Shape, direction: Vector2i) -> Array[Vector2i]:
	var relative: Array[Vector2i] = []
	for cell in Area.cells(shape, 15, ORIGIN, direction):
		relative.append(cell - ORIGIN)
	relative.sort()
	return relative


func _sorted(cells: Array[Vector2i]) -> Array[Vector2i]:
	var copy := cells.duplicate()
	copy.sort()
	return copy


# --- Cône de 15 ft ---------------------------------------------------------


func test_cone_straight_ahead_covers_five_cells() -> void:
	# (1, 0) est couverte pile à moitié : elle compte.
	var expected: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, -1), Vector2i(3, 0), Vector2i(3, 1)]
	assert_array(_cells(Area.Shape.CONE, Vector2i(1, 0))).is_equal(_sorted(expected))


func test_cone_on_the_diagonal_covers_six_cells() -> void:
	var expected: Array[Vector2i] = [
		Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)
	]
	assert_array(_cells(Area.Shape.CONE, Vector2i(1, 1))).is_equal(_sorted(expected))


func test_cone_turns_with_its_direction() -> void:
	# Vers le nord : le même cône, tourné.
	var expected: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, -3), Vector2i(0, -3), Vector2i(1, -3)
	]
	assert_array(_cells(Area.Shape.CONE, Vector2i(0, -1))).is_equal(_sorted(expected))
	var north_west: Array[Vector2i] = [
		Vector2i(-1, -1), Vector2i(-2, -1), Vector2i(-1, -2), Vector2i(-2, -2), Vector2i(-3, -2), Vector2i(-2, -3)
	]
	assert_array(_cells(Area.Shape.CONE, Vector2i(-1, -1))).is_equal(_sorted(north_west))


func test_every_direction_gives_a_cone_of_the_same_size() -> void:
	for direction in Area.DIRECTIONS:
		var size := 6 if direction.x != 0 and direction.y != 0 else 5
		assert_int(_cells(Area.Shape.CONE, direction).size()).is_equal(size)


# --- Cube de 15 ft ---------------------------------------------------------


func test_cube_straight_ahead_has_the_caster_at_the_middle_of_a_face() -> void:
	var expected: Array[Vector2i] = []
	for x in range(1, 4):
		for y in range(-1, 2):
			expected.append(Vector2i(x, y))
	assert_array(_cells(Area.Shape.CUBE, Vector2i(1, 0))).is_equal(_sorted(expected))


func test_cube_on_the_diagonal_starts_at_the_casters_corner() -> void:
	var expected: Array[Vector2i] = []
	for x in range(-3, 0):
		for y in range(1, 4):
			expected.append(Vector2i(x, y))
	assert_array(_cells(Area.Shape.CUBE, Vector2i(-1, 1))).is_equal(_sorted(expected))


func test_area_never_includes_the_casters_cell() -> void:
	for direction in Area.DIRECTIONS:
		assert_bool(Area.cells(Area.Shape.CONE, 15, ORIGIN, direction).has(ORIGIN)).is_false()
		assert_bool(Area.cells(Area.Shape.CUBE, 15, ORIGIN, direction).has(ORIGIN)).is_false()


# --- Direction choisie au pointeur -----------------------------------------


func test_direction_toward_snaps_to_the_nearest_of_eight() -> void:
	assert_object(Area.direction_toward(ORIGIN, ORIGIN + Vector2i(4, 1))).is_equal(Vector2i(1, 0))
	assert_object(Area.direction_toward(ORIGIN, ORIGIN + Vector2i(3, 2))).is_equal(Vector2i(1, 1))
	assert_object(Area.direction_toward(ORIGIN, ORIGIN + Vector2i(-1, -3))).is_equal(Vector2i(0, -1))
	assert_object(Area.direction_toward(ORIGIN, ORIGIN + Vector2i(-2, 2))).is_equal(Vector2i(-1, 1))
	assert_object(Area.direction_toward(ORIGIN, ORIGIN)).is_equal(Vector2i.ZERO)
