## Glossaire au survol, en cascade (sur le modèle de Baldur's Gate 3) : un mot
## souligné survolé un instant ouvre sa bulle (GlossaryBubble) ; les mots de
## la bulle ouvrent la suivante, à côté ; la chaîne se referme quand la souris
## s'en éloigne. Survol seulement, sans bulle épinglée (décision du
## commanditaire, 2026-12-09).
##
## Autoload rangé dans `ui/`, comme ScreenFilter : un seul glossaire pour
## tous les écrans. Un écran y branche ses textes (`attach`, liens posés par
## Glossary.link) ou signale le survol d'un contrôle sans texte (`hover`, les
## cases de coût par exemple).
##
## Note Godot : ce CanvasLayer (layer 98) passe au-dessus des écrans, mais
## sous le filtre 1-bit (layer 99) : les bulles sont tramées comme le reste.
extends CanvasLayer

## Survol avant d'ouvrir une bulle, en secondes.
const OPEN_DELAY := 0.4
## Temps laissé pour glisser d'une bulle à l'autre avant de fermer.
const CLOSE_DELAY := 0.3
## Écart entre une bulle et ce qu'elle explique.
const GAP := 8.0
const SCREEN_MARGIN := 8.0

## Délais en cours (les tests les mettent à zéro).
var open_delay := OPEN_DELAY
var close_delay := CLOSE_DELAY
## Position de la souris imposée par un test ; INF : la vraie.
var pointer_override := Vector2.INF

## Les bulles ouvertes, de la première à la plus profonde.
var _bubbles: Array[GlossaryBubble] = []
## Lien ou contrôle survolé : le mot, le niveau de la bulle qu'il ouvre
## (0 depuis un écran, n + 1 depuis la bulle n), et où le placer.
var _hovered_id: StringName = &""
var _hovered_level := -1
var _hovered_anchor := Rect2()
var _hover_time := 0.0
var _away_time := 0.0
var _glossary: Glossary


func _ready() -> void:
	layer = 98
	process_mode = Node.PROCESS_MODE_ALWAYS


## Le glossaire des liens : celui du jeu, sauf si un test en donne un.
func glossary() -> Glossary:
	if _glossary == null:
		_glossary = Glossary.shared()
	return _glossary


func set_glossary(value: Glossary) -> void:
	_glossary = value
	close_all()


## Branche le survol des liens d'un texte (posés par Glossary.link).
func attach(label: RichTextLabel) -> void:
	label.meta_underlined = true
	if label.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.meta_hover_started.connect(_on_meta_hover_started.bind(label))
	label.meta_hover_ended.connect(_on_meta_hover_ended)


## Un mot survolé : sa bulle s'ouvre au niveau `level`, à côté de `anchor`
## (coordonnées de l'écran), après OPEN_DELAY.
func hover(id: StringName, level: int, anchor: Rect2) -> void:
	if glossary().entry(id) == null:
		return
	if id != _hovered_id or level != _hovered_level:
		_hover_time = 0.0
	_hovered_id = id
	_hovered_level = level
	_hovered_anchor = anchor


## La souris a quitté le mot ou le contrôle survolé.
func unhover() -> void:
	_hovered_id = &""
	_hovered_level = -1


func close_all() -> void:
	_truncate(0)
	unhover()


func is_open() -> bool:
	return not _bubbles.is_empty()


## Les mots des bulles ouvertes, de la première à la plus profonde.
func open_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for bubble in _bubbles:
		ids.append(bubble.entry_id)
	return ids


## La bulle de ce niveau, ou `null`.
func bubble(level: int) -> GlossaryBubble:
	return _bubbles[level] if level < _bubbles.size() else null


## La souris est-elle sur une bulle ?
func is_pointer_over() -> bool:
	return _deepest_under_pointer() >= 0


## Où est la souris (ou celle qu'un test impose).
func pointer() -> Vector2:
	if pointer_override != Vector2.INF:
		return pointer_override
	return get_viewport().get_mouse_position()


func _process(delta: float) -> void:
	_open_hovered(delta)
	_close_left(delta)


func _open_hovered(delta: float) -> void:
	if _hovered_level < 0:
		return
	var current := bubble(_hovered_level)
	if current != null and current.entry_id == _hovered_id:
		return
	_hover_time += delta
	if _hover_time < open_delay:
		return
	_truncate(_hovered_level)
	_open(_hovered_id, _hovered_anchor)


## Les bulles que la souris a quittées (ni elles, ni une plus profonde, ni le
## mot qui les a ouvertes) se ferment après CLOSE_DELAY.
func _close_left(delta: float) -> void:
	var keep := maxi(_deepest_under_pointer() + 1, _hovered_level + 1)
	if _bubbles.size() <= keep:
		_away_time = 0.0
		return
	_away_time += delta
	if _away_time >= close_delay:
		_truncate(keep)
		_away_time = 0.0


func _open(id: StringName, anchor: Rect2) -> void:
	var entry := glossary().entry(id)
	var opened := GlossaryBubble.new(entry, glossary())
	add_child(opened)
	attach(opened.body_label)
	_bubbles.append(opened)
	opened.reset_size()
	_place(opened, anchor)
	# Note Godot : le texte n'est mis en page qu'à la frame suivante ; la
	# hauteur, et donc la place, se recalculent alors.
	_place_after_layout.call_deferred(opened, anchor)


func _place_after_layout(opened: GlossaryBubble, anchor: Rect2) -> void:
	if is_instance_valid(opened):
		opened.reset_size()
		_place(opened, anchor)


## À droite de `anchor`, en haut aligné sur lui ; à gauche s'il n'y a pas la
## place ; toujours dans l'écran.
func _place(opened: GlossaryBubble, anchor: Rect2) -> void:
	var screen := opened.get_viewport_rect().size
	var width := opened.size.x
	var x := anchor.end.x + GAP
	if x + width > screen.x - SCREEN_MARGIN:
		x = anchor.position.x - GAP - width
	var y := anchor.position.y
	opened.position = Vector2(
		clampf(x, SCREEN_MARGIN, maxf(screen.x - width - SCREEN_MARGIN, SCREEN_MARGIN)),
		clampf(y, SCREEN_MARGIN, maxf(screen.y - opened.size.y - SCREEN_MARGIN, SCREEN_MARGIN)),
	)


func _truncate(count: int) -> void:
	while _bubbles.size() > count:
		var last: GlossaryBubble = _bubbles.pop_back()
		last.queue_free()


func _deepest_under_pointer() -> int:
	var at := pointer()
	for i in range(_bubbles.size() - 1, -1, -1):
		if _bubbles[i].get_global_rect().has_point(at):
			return i
	return -1


## Un lien d'un texte : niveau 0 depuis un écran, n + 1 depuis la bulle n.
## Une bulle de la chaîne s'ouvre à côté de sa mère, à hauteur du mot ; une
## autre, à côté du mot.
func _on_meta_hover_started(meta: Variant, label: RichTextLabel) -> void:
	var at := pointer()
	var word := Rect2(at - Vector2(0, 12), Vector2(1, 24))
	for i in _bubbles.size():
		if _bubbles[i].body_label == label:
			var parent := _bubbles[i].get_global_rect()
			hover(StringName(str(meta)), i + 1, Rect2(parent.position.x, word.position.y, parent.size.x, 1))
			return
	hover(StringName(str(meta)), 0, word)


func _on_meta_hover_ended(_meta: Variant) -> void:
	unhover()
