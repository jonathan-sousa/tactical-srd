## Plateau à l'échelle : la taille des cases suit la carte et la place que
## l'interface lui réserve, sans dépasser celle pour laquelle les tuiles et
## les pions sont dessinés.
extends GdUnitTestSuite

## Place réservée au plateau dans l'écran actuel (BoardArea).
const AREA := Vector2(768, 512)
## Grille, taille de case attendue dans AREA.
const FITS: Array[Array] = [
	[Vector2i(12, 8), 64],
	[Vector2i(10, 10), 51],
	[Vector2i(16, 8), 48],
	[Vector2i(13, 9), 56],
]


func test_cells_fit_the_area() -> void:
	for case: Array in FITS:
		var grid: Vector2i = case[0]
		var expected: int = case[1]
		assert_int(BoardView.fitted_cell_size(AREA, grid)).override_failure_message(str(grid)).is_equal(expected)


func test_small_maps_keep_full_size_cells() -> void:
	assert_int(BoardView.fitted_cell_size(AREA, Vector2i(6, 6))).is_equal(BoardView.MAX_CELL_SIZE)


func test_empty_grid_keeps_full_size_cells() -> void:
	assert_int(BoardView.fitted_cell_size(AREA, Vector2i.ZERO)).is_equal(BoardView.MAX_CELL_SIZE)


func test_cells_never_vanish() -> void:
	assert_int(BoardView.fitted_cell_size(Vector2(10, 10), Vector2i(40, 40))).is_equal(1)


func test_fit_centers_the_board_in_the_area() -> void:
	var board: BoardView = auto_free(BoardView.new())
	board.grid_size = Vector2i(10, 10)
	var changed := board.fit(Rect2(Vector2(32, 104), AREA))
	assert_bool(changed).is_true()
	assert_int(board.cell_size).is_equal(51)
	# 10 cases de 51 : 510 px, centrés dans 768 × 512.
	assert_vector(board.position).is_equal(Vector2(32 + 129, 104 + 1))
	assert_vector(board.cell_center(Vector2i(0, 0))).is_equal(Vector2(25.5, 25.5))
	assert_vector(board.token_scale()).is_equal(Vector2.ONE * 51.0 / 64.0)


func test_fit_reports_no_change_when_the_size_holds() -> void:
	var board: BoardView = auto_free(BoardView.new())
	board.grid_size = Vector2i(12, 8)
	assert_bool(board.fit(Rect2(Vector2(32, 104), AREA))).is_false()
	assert_vector(board.position).is_equal(Vector2(32, 104))
