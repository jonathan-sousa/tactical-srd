## Changement de scène : fondu au noir, double clic ignoré, dernière demande
## gardée pendant un fondu. Sur une instance à part, dont le changement de
## scène est simulé : le vrai remplacerait le lanceur des tests.
extends GdUnitTestSuite

const RouterScript := preload("res://autoload/scene_router.gd")

var _router: RouterScript
## Scènes que le routeur aurait ouvertes.
var _opened: Array[String] = []


func before_test() -> void:
	_opened.clear()
	_router = auto_free(RouterScript.new())
	_router.fade_duration = 0.01
	_router.on_open = func(scene_path: String) -> void: _opened.append(scene_path)
	add_child(_router)


func after_test() -> void:
	get_tree().paused = false


## Attend la fin des changements en cours.
func _wait_until_idle() -> void:
	for _frame: int in 120:
		if not _router.is_changing():
			return
		await get_tree().process_frame


func test_a_change_fades_to_black_opens_the_scene_then_fades_back() -> void:
	var veil := _router.get_child(0) as ColorRect
	_router.go_to(SceneRouter.MENU)
	assert_bool(_router.is_changing()).is_true()
	# Pendant le fondu, le voile arrête la souris.
	assert_int(veil.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	await _wait_until_idle()
	assert_array(_opened).contains_exactly([SceneRouter.MENU])
	assert_float(veil.modulate.a).is_equal(0.0)
	assert_int(veil.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_double_click_opens_the_scene_once() -> void:
	_router.go_to(SceneRouter.OPTIONS)
	_router.go_to(SceneRouter.OPTIONS)
	await _wait_until_idle()
	assert_array(_opened).contains_exactly([SceneRouter.OPTIONS])


func test_only_the_last_request_during_a_change_is_played_next() -> void:
	_router.go_to(SceneRouter.MENU)
	_router.go_to(SceneRouter.OPTIONS)
	_router.go_to(SceneRouter.CREDITS)
	await _wait_until_idle()
	assert_array(_opened).contains_exactly([SceneRouter.MENU, SceneRouter.CREDITS])


func test_asking_again_for_the_scene_being_opened_cancels_the_waiting_one() -> void:
	_router.go_to(SceneRouter.MENU)
	_router.go_to(SceneRouter.OPTIONS)
	_router.go_to(SceneRouter.MENU)
	await _wait_until_idle()
	assert_array(_opened).contains_exactly([SceneRouter.MENU])


func test_a_change_lifts_the_pause() -> void:
	get_tree().paused = true
	_router.go_to(SceneRouter.MENU)
	await _wait_until_idle()
	assert_bool(get_tree().paused).is_false()
