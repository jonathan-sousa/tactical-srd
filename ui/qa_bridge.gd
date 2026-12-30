## Pont des testeurs : laisse un agent de QA jouer le jeu exporté comme un
## joueur, sans rien savoir de son code. Il voit l'écran et agit à la souris
## et au clavier, rien de plus : aucune commande ne lit l'état du jeu.
##
##     ProjetPhenix.x86_64 -- --qa [--qa-port=47800]
##
## Sans `--qa`, rien n'écoute. Avec, le jeu attend en local (127.0.0.1)
## des commandes d'une ligne, et répond par une ligne de JSON :
##
## - `screenshot` : capture de l'écran, en PNG ; rend son chemin.
## - `screen` : les textes visibles (boutons, libellés, bulles), avec leur
##   rectangle, comme un lecteur d'écran.
## - `click X Y [right]`, `move X Y`, `scroll X Y up|down` : la souris, en
##   pixels de l'écran de base (1280 × 720, ceux de la capture).
## - `key NOM` : une touche, avec ses modificateurs (`Enter`, `Escape`, `1`,
##   `Ctrl+Z`).
## - `report` : le paquet de bug (BugReport) ; rend son dossier.
## - `version` : la version du jeu.
##
## F9, avec ou sans `--qa`, enregistre aussi un paquet de bug : le testeur
## humain s'en sert de la même façon.
##
## Autoload rangé dans `ui/`, comme ScreenFilter : il appartient à la
## présentation. Note Godot : les gestes passent par Input.parse_input_event,
## la même voie que ceux du système ; le jeu ne les distingue pas d'une
## vraie souris. Ce CanvasLayer (layer 96) porte l'avis « rapport
## enregistré », sous le filtre 1-bit (layer 99), qui le trame.
extends CanvasLayer

const DEFAULT_PORT := 47800
const HOST := "127.0.0.1"
const REPORT_KEY := KEY_F9
## Durée de l'avis « rapport enregistré », en secondes.
const NOTICE_DURATION := 4.0
const NOTICE_MARGIN := 16.0

## Vrai si le pont écoute (option `--qa`).
var listening := false

var _server := TCPServer.new()
## Connexions ouvertes, avec ce qu'elles ont envoyé sans fin de ligne.
var _peers: Array[StreamPeerTCP] = []
var _buffers: Dictionary[StreamPeerTCP, String] = {}
## Connexions dont une commande est en cours (un clic prend trois images).
var _busy: Dictionary[StreamPeerTCP, bool] = {}
var _notice := Label.new()
var _notice_time := 0.0


func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	_notice.visible = false
	# La police des textes longs, en casse mixte : le chemin se lit tel quel.
	_notice.theme_type_variation = &"StoryLabel"
	_notice.position = Vector2(NOTICE_MARGIN, NOTICE_MARGIN)
	add_child(_notice)
	var options := parse(OS.get_cmdline_user_args())
	if options["enabled"]:
		listen(options["port"])


## Lit les options du pont : `--qa` l'allume, `--qa-port=N` choisit le port.
static func parse(args: PackedStringArray) -> Dictionary:
	var options := {"enabled": false, "port": DEFAULT_PORT}
	for arg in args:
		if arg == "--qa":
			options["enabled"] = true
		elif arg.begins_with("--qa-port="):
			options["port"] = int(arg.get_slice("=", 1))
	return options


## Ouvre le pont sur `port`, en local seulement.
func listen(port: int) -> Error:
	var error := _server.listen(port, HOST)
	listening = error == OK
	if listening:
		print("Pont des testeurs : %s:%d" % [HOST, port])
	else:
		push_error("Pont des testeurs : port %d indisponible (%s)" % [port, error_string(error)])
	return error


func stop() -> void:
	_server.stop()
	for peer in _peers:
		peer.disconnect_from_host()
	_peers.clear()
	_buffers.clear()
	_busy.clear()
	listening = false


func _process(delta: float) -> void:
	if _notice.visible:
		_notice_time -= delta
		_notice.visible = _notice_time > 0.0
	if not listening:
		return
	while _server.is_connection_available():
		var peer := _server.take_connection()
		_peers.append(peer)
		_buffers[peer] = ""
	for peer: StreamPeerTCP in _peers.duplicate():
		_poll(peer)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == REPORT_KEY:
		show_notice(Texts.BUG_REPORT_SAVED % ProjectSettings.globalize_path(BugReport.create(get_tree())))


## Affiche un avis en haut à gauche, quelques secondes.
func show_notice(text: String) -> void:
	_notice.text = text
	_notice.visible = true
	_notice_time = NOTICE_DURATION


func _poll(peer: StreamPeerTCP) -> void:
	peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		_peers.erase(peer)
		_buffers.erase(peer)
		_busy.erase(peer)
		return
	var available := peer.get_available_bytes()
	if available > 0:
		var received: Array = peer.get_data(available)
		var bytes: PackedByteArray = received[1]
		_buffers[peer] += bytes.get_string_from_utf8()
	if _busy.get(peer, false) or not _buffers[peer].contains("\n"):
		return
	var line := _buffers[peer].get_slice("\n", 0)
	_buffers[peer] = _buffers[peer].substr(line.length() + 1)
	_busy[peer] = true
	var answer := await run(line.strip_edges())
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		peer.put_data((JSON.stringify(answer) + "\n").to_utf8_buffer())
	_busy[peer] = false


## Exécute une commande du testeur et rend la réponse.
func run(line: String) -> Dictionary:
	var words := line.split(" ", false)
	if words.is_empty():
		return _refuse("commande vide")
	var arguments := words.slice(1)
	match words[0]:
		"version":
			return {"ok": true, "version": ProjectSettings.get_setting("application/config/version")}
		"screenshot":
			return _screenshot()
		"screen":
			return {"ok": true, "items": visible_texts(get_tree().root)}
		"click", "move", "scroll":
			return await _mouse(words[0], arguments)
		"key":
			return await _key(" ".join(arguments))
		"report":
			return {"ok": true, "path": ProjectSettings.globalize_path(BugReport.create(get_tree()))}
	return _refuse("commande inconnue : " + words[0])


func _screenshot() -> Dictionary:
	var image := get_viewport().get_texture().get_image()
	if image == null:
		return _refuse("pas d'image (jeu sans écran ?)")
	var path := "user://qa/screenshot_%d.png" % Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	return {"ok": true, "path": ProjectSettings.globalize_path(path), "size": [image.get_width(), image.get_height()]}


func _mouse(command: String, arguments: PackedStringArray) -> Dictionary:
	if arguments.size() < 2 or not arguments[0].is_valid_int() or not arguments[1].is_valid_int():
		return _refuse(command + " attend X Y")
	var base := Vector2(int(arguments[0]), int(arguments[1]))
	var option := arguments[2] if arguments.size() > 2 else ""
	var window := get_tree().root.get_final_transform() * base
	Input.warp_mouse(window)
	for event in mouse_events(command, window, option):
		Input.parse_input_event(event)
		await get_tree().process_frame
	return {"ok": true}


## Les événements d'un geste de souris, à la position `window` (pixels de
## la fenêtre) : un déplacement, puis l'appui et le relâché du bouton.
static func mouse_events(command: String, window: Vector2, option: String) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	var motion := InputEventMouseMotion.new()
	motion.position = window
	motion.global_position = window
	events.append(motion)
	var button := MOUSE_BUTTON_RIGHT if option == "right" else MOUSE_BUTTON_LEFT
	if command == "scroll":
		button = MOUSE_BUTTON_WHEEL_DOWN if option == "down" else MOUSE_BUTTON_WHEEL_UP
	elif command != "click":
		return events
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = window
		click.global_position = window
		click.button_index = button
		click.pressed = pressed
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
		events.append(click)
	return events


func _key(name: String) -> Dictionary:
	var events := key_events(name)
	if events.is_empty():
		return _refuse("touche inconnue : " + name)
	for event in events:
		Input.parse_input_event(event)
		await get_tree().process_frame
	return {"ok": true}


## L'appui et le relâché de la touche `name` (`Enter`, `Ctrl+Z`) ; vide si
## le nom est inconnu.
static func key_events(name: String) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	var code := OS.find_keycode_from_string(name)
	var keycode := code & KEY_CODE_MASK
	if keycode == KEY_NONE:
		return events
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		event.ctrl_pressed = code & KEY_MASK_CTRL != 0
		event.shift_pressed = code & KEY_MASK_SHIFT != 0
		event.alt_pressed = code & KEY_MASK_ALT != 0
		events.append(event)
	return events


## Les textes visibles sous `root` : boutons, libellés et textes riches, avec
## leur rectangle en pixels de l'écran de base.
static func visible_texts(root: Node) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var screen := Rect2(Vector2.ZERO, root.get_viewport().get_visible_rect().size)
	for node in _descendants(root):
		var menu := node as PopupMenu
		if menu != null and menu.visible:
			items.append(_describe_menu(menu))
			continue
		var control := node as Control
		if control == null or not control.is_visible_in_tree() or _is_transparent(control):
			continue
		var item := _describe(control)
		if item.is_empty():
			continue
		var rect := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		var window := control.get_viewport() as Window
		if window != null and window != root:
			rect.position += Vector2(window.position)
		if not rect.intersects(screen):
			continue
		item["x"] = roundi(rect.position.x)
		item["y"] = roundi(rect.position.y)
		item["w"] = roundi(rect.size.x)
		item["h"] = roundi(rect.size.y)
		items.append(item)
	return items


## Un texte effacé par sa transparence (la consigne « Clic ou Entrée » du
## récit, pendant les choix) est caché pour le joueur, même visible pour Godot.
static func _is_transparent(item: CanvasItem) -> bool:
	var alpha := item.self_modulate.a
	var node: Node = item
	while node is CanvasItem:
		alpha *= (node as CanvasItem).modulate.a
		node = node.get_parent()
	return alpha < 0.05


## Une liste déroulante ouverte : ses choix dans l'ordre, de haut en bas,
## répartis sur la hauteur de la liste.
static func _describe_menu(menu: PopupMenu) -> Dictionary:
	var choices: Array[String] = []
	for index in menu.item_count:
		choices.append(menu.get_item_text(index))
	return {
		"kind": "menu",
		"choices": choices,
		"x": menu.position.x,
		"y": menu.position.y,
		"w": menu.size.x,
		"h": menu.size.y,
	}


static func _describe(control: Control) -> Dictionary:
	var button := control as BaseButton
	if button != null:
		var text := (button as Button).text if button is Button else ""
		if text.is_empty() and button.tooltip_text.is_empty():
			return {}
		return {"kind": "button", "text": text, "hint": button.tooltip_text, "disabled": button.disabled}
	var label := control as Label
	if label != null and not label.text.strip_edges().is_empty():
		return {"kind": "label", "text": label.text}
	var rich := control as RichTextLabel
	if rich != null and not rich.get_parsed_text().strip_edges().is_empty():
		return {"kind": "text", "text": rich.get_parsed_text()}
	return {}


static func _descendants(node: Node) -> Array[Node]:
	var nodes: Array[Node] = []
	for child in node.get_children(true):
		nodes.append(child)
		nodes.append_array(_descendants(child))
	return nodes


static func _refuse(reason: String) -> Dictionary:
	return {"ok": false, "error": reason}
