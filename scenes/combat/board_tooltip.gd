## Bulle d'information au survol du plateau : un titre, le cartouche d'un
## combattant s'il s'agit de lui (CombatantSummary : CA, PV, effets) et
## quelques lignes. Elle suit la souris sans sortir de la zone
## du plateau, et ne capte alors jamais les clics.
##
## Posée à une place fixe (`show_near`, `show_in` : les lignes du menu), ses
## mots des règles sont soulignés et s'expliquent au survol (GlossaryLayer) :
## elle capte alors la souris, et `release` la laisse un instant ouverte, le
## temps d'y amener la souris.
##
## Elle n'affiche que ce qu'on lui donne : HoverPreview (survol du plateau)
## et ActionBar (survol d'un bouton) composent le texte avec les classes de
## textes de ui/, à partir de ce que dit le moteur.
##
## Note Godot : un RichTextLabel comprend le BBCode ([color=…], [b]…), une
## petite syntaxe de balises proche du HTML, pour colorer une partie du texte.
class_name BoardTooltip
extends PanelContainer

## Écart entre le curseur et la bulle, en pixels.
const CURSOR_OFFSET := Vector2(20, 20)
const WIDTH := 320.0
const FONT_SIZE := 16
## Marges intérieures de la bulle (style TooltipPanel : 12 px de chaque côté).
const TEXT_MARGIN := 24.0
## Écart entre une bulle ancrée et son bouton, en pixels.
const ANCHOR_GAP := 8.0
## Temps laissé à la souris pour aller d'une ligne du menu à sa bulle, en
## secondes.
const LINGER := 0.3

## Zone où la bulle doit rester (celle du plateau), en coordonnées globales.
var bounds := Rect2()
## Zone que la bulle ne doit pas cacher si elle peut l'éviter (ligne de tir,
## trajet), en coordonnées globales. Vide : rien à éviter.
var keep_clear := Rect2()
## Suit la souris (plateau), ou reste où on l'a posée (boutons d'action).
var follows_mouse := true
## Délai en cours avant de cacher une bulle relâchée (les tests le changent).
var linger := LINGER
## Quand elle est ancrée (voir `show_near`) : la zone à côté de laquelle elle
## se place, et de quel côté.
var _anchor := Rect2()
var _beside := false
## Placée en bas de la zone `_anchor` (panneau droit), au lieu d'à côté.
var _inside := false

var _title_label: RichTextLabel
var _summary := CombatantSummary.new()
var _body_label: RichTextLabel
## Relâchée (voir `release`) : depuis combien de temps la souris est ailleurs.
var _released := false
var _away_time := 0.0


func _init() -> void:
	# Note Godot : MOUSE_FILTER_IGNORE laisse passer la souris au plateau
	# dessous, comme `pointer-events: none` en CSS.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	# Même style que les infobulles des boutons (ui/theme.tres) : fond sombre
	# et fin liseré doré.
	theme_type_variation = &"TooltipPanel"
	hide()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_title_label = _make_label()
	box.add_child(_title_label)
	_summary.hide()
	box.add_child(_summary)
	_body_label = _make_label()
	box.add_child(_body_label)
	for label: RichTextLabel in [_title_label, _body_label]:
		GlossaryLayer.attach(label)


static func _make_label() -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Largeur connue d'avance : sans elle, le texte se met d'abord en page sur
	# une largeur nulle, un mot par ligne, et la bulle devient immense.
	label.custom_minimum_size = Vector2(WIDTH - TEXT_MARGIN, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pas de cadre propre au texte : seul celui de la bulle se voit.
	label.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	label.add_theme_font_size_override(&"normal_font_size", FONT_SIZE)
	label.add_theme_font_size_override(&"bold_font_size", FONT_SIZE + 1)
	return label


## Affiche la bulle, qui suit la souris. Un titre ou un corps vide est
## masqué ; le cartouche aussi, jusqu'à `show_summary`.
func show_content(title: String, body: String) -> void:
	_set_texts(title, body, false)
	follows_mouse = true
	show()
	_fit()


## Ajoute à la bulle affichée le cartouche de ce combattant (voir
## CombatantSummary) ; `exact` : ses PV en chiffres, sinon son état.
func show_summary(state: CombatState, combatant: Combatant, exact: bool) -> void:
	_summary.show_combatant(state, combatant, exact)
	_summary.show()
	_fit()


## La hauteur suit le texte : on repart de la plus petite taille. Note
## Godot : le texte n'est mis en page qu'à la frame suivante, d'où un second
## ajustement différé (call_deferred).
func _fit() -> void:
	_resize()
	_resize.call_deferred()


func _resize() -> void:
	size = Vector2(WIDTH, 0)
	reset_size()
	if follows_mouse:
		_follow_mouse()
	else:
		_place_anchored()


## Affiche la bulle à une place fixe, près de `rect` (un bouton, en
## coordonnées globales) : au-dessus, ou à sa droite si `beside`. Elle ne
## sort pas de l'écran.
func show_near(title: String, body: String, rect: Rect2, beside: bool = false) -> void:
	_set_texts(title, body, true)
	follows_mouse = false
	_anchor = rect
	_beside = beside
	_inside = false
	show()
	_fit()


## Bulle posée en bas de `area`, centrée : pour les boutons du menu, sur
## le panneau droit, sans rien cacher du plateau.
func show_in(title: String, body: String, area: Rect2) -> void:
	show_near(title, body, area)
	_inside = true
	_fit()


func _place_anchored() -> void:
	var screen := get_viewport_rect().size
	var at := Vector2(_anchor.position.x, _anchor.position.y - ANCHOR_GAP - size.y)
	# Pas la place au-dessus (une pastille d'initiative) : en dessous.
	if at.y < 8.0:
		at.y = _anchor.end.y + ANCHOR_GAP
	if _inside:
		at = Vector2(_anchor.position.x + (_anchor.size.x - size.x) / 2.0, _anchor.end.y - size.y - ANCHOR_GAP)
	elif _beside:
		at = Vector2(_anchor.end.x + ANCHOR_GAP, _anchor.position.y)
	global_position = Vector2(
		clampf(at.x, 8.0, maxf(screen.x - size.x - 8.0, 8.0)),
		clampf(at.y, 8.0, maxf(screen.y - size.y - 8.0, 8.0)),
	)


func hide_content() -> void:
	_released = false
	hide()


## La souris a quitté ce que la bulle explique : une bulle qui suit la souris
## se cache ; une bulle posée attend LINGER, et reste tant que la souris est
## sur elle ou sur une bulle du glossaire.
func release() -> void:
	if follows_mouse:
		hide_content()
		return
	_released = true
	_away_time = 0.0


## Titre et corps ; liés au glossaire et survolables si la bulle est posée.
func _set_texts(title: String, body: String, linked: bool) -> void:
	_released = false
	_summary.hide()
	# Note Godot : MOUSE_FILTER_STOP capte la souris (la bulle posée), IGNORE
	# la laisse passer au plateau dessous (la bulle qui suit la souris).
	mouse_filter = Control.MOUSE_FILTER_STOP if linked else Control.MOUSE_FILTER_IGNORE
	for pair: Array in [[_title_label, title], [_body_label, body]]:
		var label: RichTextLabel = pair[0]
		var text: String = pair[1]
		label.text = GlossaryLayer.glossary().link(text) if linked else text
		label.visible = not text.is_empty()
		label.mouse_filter = Control.MOUSE_FILTER_PASS if linked else Control.MOUSE_FILTER_IGNORE


## Texte complet affiché (titre, cartouche et corps, sans balises) : sert
## aux tests.
func text() -> String:
	var summary := _summary.text() + "\n" if _summary.visible else ""
	return "%s\n%s%s" % [_title_label.get_parsed_text(), summary, _body_label.get_parsed_text()]


## Le cartouche affiché, ou `null` : sert aux tests.
func summary() -> CombatantSummary:
	return _summary if _summary.visible else null


func _process(delta: float) -> void:
	if visible and follows_mouse:
		_follow_mouse()
	elif visible and _released:
		_linger(delta)


func _linger(delta: float) -> void:
	if get_global_rect().has_point(GlossaryLayer.pointer()) or GlossaryLayer.is_pointer_over():
		_away_time = 0.0
		return
	_away_time += delta
	if _away_time >= linger:
		hide_content()


## Près du curseur : en bas à droite de préférence, sinon dans un autre
## coin, sinon au-dessus ou en dessous de la zone à garder visible. On garde
## la première place qui tient dans le plateau sans cacher `keep_clear`.
func _follow_mouse() -> void:
	var mouse := get_global_mouse_position()
	var right := mouse.x + CURSOR_OFFSET.x
	var left := mouse.x - CURSOR_OFFSET.x - size.x
	var below := mouse.y + CURSOR_OFFSET.y
	var above := mouse.y - CURSOR_OFFSET.y - size.y
	var candidates: Array[Vector2] = [
		Vector2(right, below),
		Vector2(left, below),
		Vector2(right, above),
		Vector2(left, above),
	]
	if keep_clear.has_area():
		for x: float in [right, left]:
			candidates.append(Vector2(x, keep_clear.end.y + CURSOR_OFFSET.y))
			candidates.append(Vector2(x, keep_clear.position.y - CURSOR_OFFSET.y - size.y))
	global_position = _best_place(candidates)


func _best_place(candidates: Array[Vector2]) -> Vector2:
	if not bounds.has_area():
		return candidates[0]
	var fallback := Vector2.INF
	for at in candidates:
		var rect := Rect2(at, size)
		if not bounds.encloses(rect):
			continue
		if not keep_clear.has_area() or not rect.intersects(keep_clear):
			return at
		if fallback == Vector2.INF:
			fallback = at
	if fallback == Vector2.INF:
		fallback = candidates[0]
	return Vector2(
		clampf(fallback.x, bounds.position.x, maxf(bounds.end.x - size.x, bounds.position.x)),
		clampf(fallback.y, bounds.position.y, maxf(bounds.end.y - size.y, bounds.position.y)),
	)
