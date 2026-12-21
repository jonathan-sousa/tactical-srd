## Les deux jeux de dessins (Art) : chaque image passe par un relais, qui
## prend la version en couleur ou la version 1-bit selon la palette.
extends GdUnitTestSuite

const BOARD := "res://assets/tiles/board.png"


func after_test() -> void:
	ScreenFilter.apply_palette(Settings.palette)


func test_a_drawing_follows_the_palette() -> void:
	var board: Texture2D = load(BOARD)
	Art.set_color(true)
	var relay := Art.texture(board) as AtlasTexture
	assert_str(relay.atlas.resource_path).is_equal("res://assets/color/tiles/board.png")
	assert_vector(relay.get_size()).is_equal(board.get_size())
	Art.set_color(false)
	assert_object(Art.texture(board)).is_same(relay)
	assert_object(relay.atlas).is_same(board)


## Une région d'une planche (l'icône d'une arme) garde sa région, sur l'une
## ou l'autre planche.
func test_a_region_keeps_its_place() -> void:
	var icon := AtlasTexture.new()
	icon.atlas = load("res://assets/icons/commands.png")
	icon.region = Rect2(64, 0, 32, 32)
	Art.set_color(true)
	var relay := Art.texture(icon) as AtlasTexture
	assert_str(relay.atlas.resource_path).is_equal("res://assets/color/icons/commands.png")
	assert_that(relay.region).is_equal(icon.region)


## Sans version en couleur, l'image sert telle quelle ; sans image, rien.
func test_a_drawing_without_color_stays_itself() -> void:
	Art.set_color(true)
	var icon: Texture2D = load("res://assets/icon.png")
	assert_object((Art.texture(icon) as AtlasTexture).atlas).is_same(icon)
	assert_object(Art.texture(null)).is_null()
