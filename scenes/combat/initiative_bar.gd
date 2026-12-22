## Ordre d'initiative, en haut du plateau : le numéro du round, puis une
## pastille par combattant dans l'ordre du tour (voir Chip). Elle remplace
## la liste du groupe : les PV des héros s'y lisent aussi.
##
## La barre ne fait que lire l'état ; le contrôleur branche ses signaux
## (survol : bulle et pion mis en évidence ; clic droit : fiche).
class_name InitiativeBar
extends HBoxContainer

signal chip_hovered(combatant: Combatant, rect: Rect2)
signal chip_unhovered
signal chip_right_clicked(combatant: Combatant)

const CHIP_WIDTH := 168.0
## La plus étroite : le sprite seul. Une rencontre nombreuse (la presse : douze
## combattants) doit tenir dans la largeur de base de 1280 pixels ; une
## pastille étroite tait ce qui n'y entre pas, la bulle de survol le donne.
const MIN_CHIP_WIDTH := Chip.SPRITE_SIZE + Chip.PADDING * 2.0 + 2.0
const ROUND_FONT_SIZE := 16

var _entries: Array[InitiativeEntry] = []
var _round_label: Label
var _chips: Array[Chip] = []
## Prend la place que les pastilles laissent quand elles sont à leur plus
## large (voir _fit).
var _filler: Control


func _ready() -> void:
	_round_label = Label.new()
	_round_label.add_theme_font_size_override(&"font_size", ROUND_FONT_SIZE)
	_round_label.add_theme_color_override(&"font_color", Palette.MUTED)
	_round_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_round_label)
	_filler = Control.new()
	_filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_filler)
	resized.connect(_fit)


func set_order(entries: Array[InitiativeEntry]) -> void:
	_entries = entries
	# Note Godot : queue_free() ne libère le nœud qu'en fin d'image ; on le
	# sort tout de suite de la barre, qui sinon compterait les deux jeux.
	for chip in _chips:
		remove_child(chip)
		chip.queue_free()
	_chips.clear()
	for entry in entries:
		var chip := Chip.new()
		chip.combatant = entry.combatant
		chip.custom_minimum_size = Vector2(MIN_CHIP_WIDTH, 0)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.initiative = entry.total()
		chip.mouse_entered.connect(func() -> void: chip_hovered.emit(chip.combatant, chip.get_global_rect()))
		chip.mouse_exited.connect(func() -> void: chip_unhovered.emit())
		chip.right_clicked.connect(func() -> void: chip_right_clicked.emit(chip.combatant))
		add_child(chip)
		_chips.append(chip)
	move_child(_filler, -1)
	_fit()


## Met les pastilles à jour, vues par `viewer` (le personnage commandé) :
## un ennemi qui lui est caché est marqué « Caché ».
func refresh(state: CombatState, viewer: Combatant) -> void:
	_round_label.text = LogTexts.round_header(maxi(state.round, 1))
	var active := state.active()
	for chip in _chips:
		var combatant := chip.combatant
		var hidden := (
			viewer != null and combatant.side != viewer.side and Stealth.is_hidden_from(state, combatant, viewer)
		)
		var exact := Knowledge.shows_exact_hp(state, combatant)
		chip.active = combatant == active
		chip.status = HudTexts.chip_status(combatant, exact, hidden)
		chip.alarming = combatant.is_dying() or combatant.dead
		if exact:
			chip.hp_fraction = HitPoints.fraction(combatant.hp, combatant.definition.max_hp)
		else:
			chip.hp_fraction = HealthStatus.bar_fraction(HealthStatus.of_combatant(combatant))
		chip.queue_redraw()


func chip_of(combatant: Combatant) -> Chip:
	for chip in _chips:
		if chip.combatant == combatant:
			return chip
	return null


## Largeur des pastilles : la plus grande qui les fait toutes tenir, sans
## dépasser CHIP_WIDTH.
##
## Note Godot : un conteneur partage la place qui reste entre les enfants qui
## demandent à s'étendre (SIZE_EXPAND_FILL), au prorata de leur
## `size_flags_stretch_ratio`. Les pastilles demandent toutes la même part,
## au moins MIN_CHIP_WIDTH ; le bouche-trou prend ce qui dépasserait
## CHIP_WIDTH. La largeur minimale de la barre ne dépend donc jamais de la
## place qu'elle reçoit : avant (#180), chaque pastille demandait une part de
## cette place comme minimum, et une barre élargie une fois le restait.
func _fit() -> void:
	if _chips.is_empty():
		_filler.size_flags_stretch_ratio = 1.0
		return
	var separation := float(get_theme_constant(&"separation"))
	var room := size.x - _round_label.get_combined_minimum_size().x - separation * (_chips.size() + 1)
	var spare := room - CHIP_WIDTH * _chips.size()
	_filler.size_flags_stretch_ratio = maxf(spare / CHIP_WIDTH, 0.0)


## Pastille d'un combattant : sprite, nom court, score d'initiative, barre de
## PV et état (PV exacts, état approximatif, ou ce qui prime : mort,
## mourant, caché…). Cadre plein pendant son tour, tramé sinon ; sous le
## sprite, l'anneau de son camp, comme sous son pion (lisse pour un allié,
## dentelé pour un ennemi).
##
## Note Godot : un Control qui redéfinit _draw() se dessine lui-même (comme
## le plateau) ; ici, moins coûteux qu'une dizaine de nœuds par pastille.
## Les pastilles redessinent leur sprite avec les dessins de la palette (Art).
func on_palette_changed() -> void:
	for child in get_children():
		(child as CanvasItem).queue_redraw()


class Chip:
	extends Control

	signal right_clicked

	const SPRITE_SIZE := 32.0
	## Le nom en grand s'il tient, sinon en petit ; le score et l'état en
	## petit. La police pixel n'est nette qu'en multiples de 8 (voir Fonts).
	const NAME_FONT_SIZE := 16
	const SMALL_FONT_SIZE := 8
	const BAR_HEIGHT := 5.0
	const PIP_SIZE := 7.0
	## Six cases de jets contre la mort, leurs espaces et l'écart entre les
	## réussites et les échecs.
	const DEATH_SAVES_WIDTH := PIP_SIZE * 7.0 + 3.0 * 5.0
	const PADDING := 5.0
	const BACK_COLOR := Color(0.13, 0.1, 0.09)
	## Cadre d'une pastille hors de son tour : un gris que le filtre trame.
	const IDLE_FRAME_COLOR := Palette.SPENT
	## Anneau du camp sous le sprite : demi-largeur, aplatissement, dents.
	const MARK_RADIUS := 14.0
	const MARK_SQUASH := 0.3
	const MARK_TEETH := 8
	const MARK_TOOTH_DEPTH := 3.0
	const DEAD_ALPHA := 0.5

	var combatant: Combatant
	var initiative := 0
	var active := false
	## Texte sous la barre de PV : « 7 / 10 », « Blessé », « Mourant »…
	var status := ""
	## État à signaler en rouge (mourant, mort).
	var alarming := false
	var hp_fraction := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			accept_event()
			right_clicked.emit()

	func _draw() -> void:
		if combatant == null:
			return
		var frame := StyleBoxFlat.new()
		frame.bg_color = BACK_COLOR
		frame.set_corner_radius_all(4)
		frame.set_border_width_all(3 if active else 2)
		frame.border_color = Palette.GOLD if active else IDLE_FRAME_COLOR
		draw_style_box(frame, Rect2(Vector2.ZERO, size))
		# Mort : la pastille s'éteint.
		var fade := Color(1, 1, 1, DEAD_ALPHA) if combatant.dead else Color.WHITE
		var sprite := Art.texture(combatant.definition.sprite)
		var sprite_top := (size.y - SPRITE_SIZE) / 2.0
		var enemy := combatant.side != Combatant.Side.PLAYER
		var mark := TokenView.side_mark(
			Vector2(PADDING + SPRITE_SIZE / 2.0, sprite_top + SPRITE_SIZE - 3.0),
			MARK_RADIUS,
			MARK_SQUASH,
			enemy,
			MARK_TEETH,
			MARK_TOOTH_DEPTH
		)
		draw_polyline(mark, TokenView.side_color(enemy) * fade, 2.0)
		if sprite != null:
			draw_texture_rect(sprite, Rect2(PADDING, sprite_top, SPRITE_SIZE, SPRITE_SIZE), false, fade)
		var font := get_theme_font(&"font")
		var left := PADDING * 2.0 + SPRITE_SIZE
		var right := size.x - PADDING - 2.0
		# Pastille étroite : le sprite seul.
		if right - left < SMALL_FONT_SIZE:
			return
		# Ligne 1 : nom, et score d'initiative à droite. Le nom en grand s'il
		# tient, sinon en petit, sinon rien (la bulle de survol le donne).
		var score := str(initiative)
		var score_width := _text_width(font, score, SMALL_FONT_SIZE)
		var name_color := Palette.GOLD if active else Palette.TEXT
		var name := combatant.short_name()
		var name_room := right - left - score_width - 4.0
		var name_size := NAME_FONT_SIZE
		if _text_width(font, name, name_size) > name_room:
			name_size = SMALL_FONT_SIZE
		var baseline := PADDING + font.get_ascent(NAME_FONT_SIZE)
		if _text_width(font, name, name_size) <= name_room:
			draw_string(
				font, Vector2(left, baseline), name, HORIZONTAL_ALIGNMENT_LEFT, name_room, name_size, name_color * fade
			)
		if score_width <= right - left:
			draw_string(
				font,
				Vector2(right - score_width, baseline),
				score,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				SMALL_FONT_SIZE,
				Palette.MUTED * fade
			)
		# Ligne 2 : barre de PV ; mourant, ses jets contre la mort à la place
		# (s'ils tiennent ; sinon la barre, vide).
		var bar := Rect2(left, baseline + 3.0, right - left, BAR_HEIGHT)
		if combatant.is_dying() and bar.size.x >= DEATH_SAVES_WIDTH:
			_draw_death_saves(bar)
		else:
			draw_rect(bar, TokenView.HP_BACK_COLOR)
			draw_rect(bar, TokenView.HP_COLOR * fade, false, 1.0)
			if not combatant.dead and not combatant.is_dying():
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp_fraction, bar.size.y)), TokenView.HP_COLOR)
		# Ligne 3 : état, s'il tient en entier (« 11 / 1 » tromperait).
		if _text_width(font, status, SMALL_FONT_SIZE) > right - left:
			return
		var status_color := Palette.DANGER if alarming else Palette.MUTED
		draw_string(
			font,
			Vector2(left, size.y - PADDING - 1.0),
			status,
			HORIZONTAL_ALIGNMENT_LEFT,
			right - left,
			SMALL_FONT_SIZE,
			status_color * fade
		)

	static func _text_width(font: Font, text: String, font_size: int) -> float:
		return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x

	## Trois cases de réussites, puis trois d'échecs, vides tant que le jet
	## n'est pas acquis : une réussite remplit sa case, un échec la barre
	## d'une croix.
	func _draw_death_saves(bar: Rect2) -> void:
		var pip := Vector2(PIP_SIZE, PIP_SIZE)
		var at := Vector2(bar.position.x, bar.get_center().y - PIP_SIZE / 2.0)
		for i in HitPoints.DEATH_SAVES_NEEDED * 2:
			var is_failure := i >= HitPoints.DEATH_SAVES_NEEDED
			var count := combatant.death_save_failures if is_failure else combatant.death_save_successes
			var acquired := (i % HitPoints.DEATH_SAVES_NEEDED) < count
			if i == HitPoints.DEATH_SAVES_NEEDED:
				at.x += PIP_SIZE
			var box := Rect2(at, pip)
			draw_rect(box, TokenView.HP_BACK_COLOR)
			draw_rect(box, Palette.INK, false, 1.0)
			if acquired and is_failure:
				draw_line(box.position, box.end, Palette.INK, 2.0)
				draw_line(Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), Palette.INK, 2.0)
			elif acquired:
				draw_rect(box, Palette.INK)
			at.x += PIP_SIZE + 3.0
