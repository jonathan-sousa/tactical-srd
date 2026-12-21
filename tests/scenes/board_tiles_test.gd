## Décor du plateau : chaque case reçoit sa tuile selon ce qu'elle est, et
## seulement selon elle, pour qu'un même combat ait toujours le même décor.
extends GdUnitTestSuite


func test_each_cell_gets_the_tile_of_its_terrain() -> void:
	var board := _board()
	var obstacles: TileMapLayer = board.get_node("Obstacles")
	assert_bool(BoardView.OBSTACLE_TILES.has(obstacles.get_cell_atlas_coords(Vector2i(0, 0)))).is_true()
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(4, 0))).is_equal(BoardView.UNDERGROWTH_TILE)
	# Un muret suit ses voisins : vertical s'il en a au-dessus ou en dessous.
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(2, 2))).is_equal(BoardView.WALL_V_TILE)
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(2, 3))).is_equal(BoardView.WALL_V_TILE)
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(5, 5))).is_equal(BoardView.WALL_H_TILE)
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(6, 5))).is_equal(BoardView.WALL_H_TILE)
	# Le sol couvre toute la grille, mais seules les broussailles le cachent
	# sous une herbe : le sol d'une case encombrée reste nu.
	var floor_layer: TileMapLayer = board.get_node("Floor")
	assert_int(floor_layer.get_used_cells().size()).is_equal(64)
	assert_vector(floor_layer.get_cell_atlas_coords(Vector2i(4, 0))).is_equal(BoardView.FLOOR_TILES[0])


func test_the_same_map_always_gets_the_same_tiles() -> void:
	var first: TileMapLayer = _board().get_node("Floor")
	var second: TileMapLayer = _board().get_node("Floor")
	var bare := 0
	for cell in first.get_used_cells():
		assert_vector(second.get_cell_atlas_coords(cell)).is_equal(first.get_cell_atlas_coords(cell))
		if first.get_cell_atlas_coords(cell) == BoardView.FLOOR_TILES[0]:
			bare += 1
	# Le sol reste surtout nu : l'herbe n'est qu'un semis.
	assert_int(bare).is_greater(32)


## Le décor de la rencontre choisit la rangée de la planche : les mêmes
## rôles, aux mêmes colonnes, dans un autre dessin.
func test_the_scenery_picks_its_row() -> void:
	var board := _board(EncounterDef.DUNGEON)
	var obstacles: TileMapLayer = board.get_node("Obstacles")
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(4, 0))).is_equal(Vector2i(BoardView.UNDERGROWTH_TILE.x, 3))
	assert_vector(obstacles.get_cell_atlas_coords(Vector2i(5, 5))).is_equal(Vector2i(BoardView.WALL_H_TILE.x, 3))
	var floor_layer: TileMapLayer = board.get_node("Floor")
	for cell in floor_layer.get_used_cells():
		assert_int(floor_layer.get_cell_atlas_coords(cell).y).is_equal(3)


## La planche a une rangée par décor, en couleur comme en 1-bit.
func test_the_sheet_has_a_row_per_scenery() -> void:
	var rows := EncounterDef.SCENERIES.size() * BoardView.TILE_SIZE
	assert_int(BoardView.TILES.get_height()).is_equal(rows)
	assert_int((load(Art.COLOR_ROOT + "tiles/board.png") as Texture2D).get_height()).is_equal(rows)


func _board(scenery: StringName = EncounterDef.FOREST) -> BoardView:
	var encounter := EncounterDef.new()
	encounter.scenery = scenery
	encounter.grid_size = Vector2i(8, 8)
	encounter.blocked_cells = [Vector2i(0, 0)]
	encounter.difficult_cells = [Vector2i(4, 0)]
	encounter.low_walls = [Vector2i(2, 2), Vector2i(2, 3), Vector2i(5, 5), Vector2i(6, 5)]
	var board: BoardView = auto_free(BoardView.new())
	board.setup(encounter)
	return board
