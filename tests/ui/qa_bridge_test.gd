## Pont des testeurs (QaBridge) : un agent de QA joue comme un joueur. Il
## voit l'écran (capture, textes visibles) et agit à la souris et au
## clavier ; rien ne lit l'état du jeu. Sans `--qa`, rien n'écoute.
extends GdUnitTestSuite

## Port des tests, loin de celui du jeu.
const PORT := 47891


func after_test() -> void:
	QaBridge.stop()


func test_the_bridge_listens_only_when_asked() -> void:
	assert_bool(QaBridge.parse(PackedStringArray())["enabled"]).is_false()
	var options := QaBridge.parse(PackedStringArray(["--seed=3", "--qa", "--qa-port=5000"]))
	assert_bool(options["enabled"]).is_true()
	assert_int(options["port"]).is_equal(5000)
	assert_int(QaBridge.parse(PackedStringArray(["--qa"]))["port"]).is_equal(QaBridge.DEFAULT_PORT)
	# Les tests lancent le jeu sans `--qa` : le pont n'écoute pas.
	assert_bool(QaBridge.listening).is_false()


func test_a_click_moves_then_presses_and_releases() -> void:
	var events := QaBridge.mouse_events("click", Vector2(10, 20), "")
	assert_int(events.size()).is_equal(3)
	assert_object(events[0]).is_instanceof(InputEventMouseMotion)
	var press := events[1] as InputEventMouseButton
	var release := events[2] as InputEventMouseButton
	assert_int(press.button_index).is_equal(MOUSE_BUTTON_LEFT)
	assert_bool(press.pressed).is_true()
	assert_bool(release.pressed).is_false()
	assert_vector(release.position).is_equal(Vector2(10, 20))
	var right := QaBridge.mouse_events("click", Vector2.ZERO, "right")[1] as InputEventMouseButton
	assert_int(right.button_index).is_equal(MOUSE_BUTTON_RIGHT)
	var wheel := QaBridge.mouse_events("scroll", Vector2.ZERO, "down")[1] as InputEventMouseButton
	assert_int(wheel.button_index).is_equal(MOUSE_BUTTON_WHEEL_DOWN)
	assert_int(QaBridge.mouse_events("move", Vector2.ZERO, "").size()).is_equal(1)


func test_a_key_is_pressed_then_released() -> void:
	var events := QaBridge.key_events("Enter")
	assert_int(events.size()).is_equal(2)
	assert_int((events[0] as InputEventKey).keycode).is_equal(KEY_ENTER)
	assert_bool((events[0] as InputEventKey).pressed).is_true()
	assert_bool((events[1] as InputEventKey).pressed).is_false()
	var undo := QaBridge.key_events("Ctrl+Z")[0] as InputEventKey
	assert_int(undo.keycode).is_equal(KEY_Z)
	assert_bool(undo.ctrl_pressed).is_true()
	assert_array(QaBridge.key_events("Pas une touche")).is_empty()


func test_the_screen_lists_the_visible_texts() -> void:
	var box := auto_free(Control.new()) as Control
	box.position = Vector2(10, 10)
	var button := Button.new()
	button.text = "Nouvelle partie"
	button.position = Vector2(20, 30)
	button.size = Vector2(100, 40)
	var hidden := Label.new()
	hidden.text = "Caché"
	hidden.visible = false
	var faded := Label.new()
	faded.text = "Effacé"
	faded.modulate.a = 0.0
	var label := Label.new()
	label.text = "Projet Phénix"
	for child: Control in [button, hidden, faded, label]:
		box.add_child(child)
	get_tree().root.add_child(box)
	var items := QaBridge.visible_texts(box)
	var texts: Array[String] = []
	for item in items:
		texts.append(item["text"])
	assert_array(texts).contains_exactly(["Nouvelle partie", "Projet Phénix"])
	assert_str(items[0]["kind"]).is_equal("button")
	assert_int(items[0]["x"]).is_equal(30)
	assert_int(items[0]["y"]).is_equal(40)
	assert_int(items[0]["w"]).is_equal(roundi(button.size.x))
	assert_bool(items[0]["disabled"]).is_false()


func test_unknown_or_malformed_commands_are_refused() -> void:
	assert_bool((await QaBridge.run(""))["ok"]).is_false()
	assert_bool((await QaBridge.run("lire_etat"))["ok"]).is_false()
	assert_bool((await QaBridge.run("click 12"))["ok"]).is_false()
	assert_bool((await QaBridge.run("key Pas une touche"))["ok"]).is_false()
	var version := await QaBridge.run("version")
	assert_str(version["version"]).is_equal(ProjectSettings.get_setting("application/config/version"))


func test_a_command_and_its_answer_go_through_the_socket() -> void:
	assert_int(QaBridge.listen(PORT)).is_equal(OK)
	var peer := StreamPeerTCP.new()
	peer.connect_to_host(QaBridge.HOST, PORT)
	var answer := ""
	var sent := false
	for frame in 300:
		await get_tree().process_frame
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			continue
		if not sent:
			peer.put_data("version\n".to_utf8_buffer())
			sent = true
		if peer.get_available_bytes() > 0:
			answer += peer.get_utf8_string(peer.get_available_bytes())
		if answer.ends_with("\n"):
			break
	peer.disconnect_from_host()
	var parsed: Variant = JSON.parse_string(answer)
	assert_bool(parsed is Dictionary).is_true()
	assert_bool((parsed as Dictionary)["ok"]).is_true()


func test_a_bug_report_holds_what_reproduces_the_bug() -> void:
	var folder := BugReport.create(get_tree())
	assert_bool(folder.begins_with(BugReport.ROOT)).is_true()
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + BugReport.INFO))
	assert_bool(info is Dictionary).is_true()
	assert_str((info as Dictionary)["version"]).is_equal(ProjectSettings.get_setting("application/config/version"))
	assert_str((info as Dictionary)["palette"]).is_equal(Settings.palette)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)
