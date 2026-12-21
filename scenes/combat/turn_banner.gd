## Bandeau de tour, en haut du plateau : « Tour de Gobelin 2 », puis, pour
## un combattant joué par l'ordinateur, ce qu'il va faire avant qu'il le
## fasse (« Attaque Guerrier (Cimeterre) »). Devant le nom, l'anneau du
## camp, comme sous le pion : lisse pour un allié, dentelé pour un ennemi.
##
## Le tour d'un personnage du joueur s'annonce un instant, puis le bandeau
## s'efface ; celui d'un combattant de l'ordinateur reste jusqu'au tour
## suivant. Rien ne passe par le journal, que les parties de démo comparent
## ligne à ligne.
class_name TurnBanner
extends PanelContainer

## Anneau du camp : place réservée, demi-largeur, aplatissement, dents.
const MARK_SIZE := Vector2(32, 20)
const MARK_RADIUS := 12.0
const MARK_SQUASH := 0.45
const MARK_TEETH := 8
const MARK_TOOTH_DEPTH := 3.0
## Durées à la vitesse 1, multipliées par `Settings.pace()`.
const FADE_DURATION := 0.08
const HOLD_DURATION := 0.5

var _title_label: Label
var _intent_label: Label
var _mark: Control
var _enemy := false
var _frame: StyleBoxFlat
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = StyleBoxFlat.new()
	_frame.bg_color = Color(0.1, 0.08, 0.07, 0.92)
	_frame.set_corner_radius_all(4)
	_frame.border_width_bottom = 3
	_frame.content_margin_left = 18.0
	_frame.content_margin_right = 18.0
	_frame.content_margin_top = 4.0
	_frame.content_margin_bottom = 6.0
	add_theme_stylebox_override(&"panel", _frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title_row)
	# Note Godot : le signal `draw` d'un Control permet de dessiner dedans
	# depuis ce script, sans lui écrire une classe.
	_mark = Control.new()
	_mark.custom_minimum_size = MARK_SIZE
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_on_mark_draw)
	title_row.add_child(_mark)
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override(&"font_color", Palette.TEXT)
	title_row.add_child(_title_label)
	_intent_label = Label.new()
	_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intent_label.add_theme_color_override(&"font_color", Palette.GOLD)
	box.add_child(_intent_label)
	hide()
	_apply_text_size()
	Settings.large_text_changed.connect(func(_enabled: bool) -> void: _apply_text_size())


## Un tour commence. `lingers` : le bandeau reste (tour joué par
## l'ordinateur) ; sinon il s'efface de lui-même.
func show_turn(combatant: Combatant, lingers: bool) -> void:
	_title_label.text = TurnTexts.turn_title(combatant)
	_frame.border_color = Palette.frame()
	_enemy = combatant.side != Combatant.Side.PLAYER
	_mark.queue_redraw()
	show_intent("")
	_stop()
	show()
	modulate = Color(1, 1, 1, 0)
	var pace := Settings.pace()
	_tween = create_tween()
	_tween.tween_property(self, "modulate", Color.WHITE, FADE_DURATION * pace)
	if not lingers:
		_tween.tween_interval(HOLD_DURATION * pace)
		_fade_out(_tween)


## Ce que va faire le combattant ; vide : rien à annoncer.
func show_intent(text: String) -> void:
	_intent_label.text = text
	_intent_label.visible = not text.is_empty()
	# Le bandeau rétrécit quand la ligne d'intention disparaît.
	reset_size()


## Le combat est fini : le bandeau s'efface.
func close() -> void:
	_stop()
	if visible:
		_tween = create_tween()
		_fade_out(_tween)


func title() -> String:
	return _title_label.text if visible else ""


func intent() -> String:
	return _intent_label.text if visible and _intent_label.visible else ""


## Vrai si le tour annoncé est celui d'un ennemi (anneau dentelé).
func shows_enemy() -> bool:
	return _enemy


func _on_mark_draw() -> void:
	var points := TokenView.side_mark(_mark.size / 2.0, MARK_RADIUS, MARK_SQUASH, _enemy, MARK_TEETH, MARK_TOOTH_DEPTH)
	_mark.draw_polyline(points, TokenView.side_color(_enemy), 2.0)


func _fade_out(tween: Tween) -> void:
	tween.tween_property(self, "modulate", Color(1, 1, 1, 0), FADE_DURATION * Settings.pace())
	tween.tween_callback(hide)


func _stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _apply_text_size() -> void:
	_title_label.add_theme_font_size_override(&"font_size", Settings.font_size(20, 24))
	_intent_label.add_theme_font_size_override(&"font_size", Settings.font_size(16, 19))
