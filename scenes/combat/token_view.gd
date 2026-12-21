## Pion d'un combattant : son sprite (CharacterDef.sprite, 32 px agrandi ×2)
## sur une forme qui dit son camp (un anneau pour un allié, un anneau dentelé
## pour un ennemi), avec une barre de PV. Sans sprite, un disque avec les
## deux premières lettres du nom.
##
## Un ennemi caché est montré en transparence à sa dernière position connue
## (`cell`), qui n'est pas forcément sa vraie case.
##
## Les animations sont des fonctions qu'on attend avec `await` :
## EventPlayer joue ainsi les événements les uns après les autres.
class_name TokenView
extends Node2D

## Émis à chaque case franchie pendant un déplacement (bruit de pas).
signal stepped

const RADIUS := 24.0
const ACTIVE_RING_COLOR := Palette.GOLD
const HIGHLIGHT_COLOR := Color.WHITE
## Barre de PV, d'une seule encre : sa longueur dit ce qui reste, son cadre
## la longueur pleine.
const HP_BACK_COLOR := Palette.PAPER
const HP_COLOR := Palette.INK
const HP_BAR_DURATION := 0.35
## Numéro du combattant : un disque sombre cerclé d'encre.
const BADGE_RADIUS := 9.0
## Pictogrammes des effets (Icons.effect), en haut à droite du pion : leurs
## 16 px d'origine, sur un carré sombre pour se détacher du sprite.
const EFFECT_SIZE := 16.0
const EFFECT_PADDING := 1.0
const STEP_DURATION := 0.12
## Taille du texte de l'étiquette (vue tactique).
const LABEL_FONT_SIZE := 14
## Sprite de 32 px agrandi ×2 : toute la case, remonté pour laisser voir
## l'anneau et la barre de PV sous ses pieds.
const SPRITE_SIZE := 64.0
const SPRITE_LIFT := 8.0
## Anneau sous les pieds : centre, demi-largeur, aplatissement ; dents de
## l'anneau d'un ennemi (nombre, profondeur en pixels).
const FOOTING_Y := 18.0
const FOOTING_RADIUS := 28.0
const FOOTING_SQUASH := 0.35
const FOOTING_TEETH := 12
const FOOTING_TOOTH_DEPTH := 5.0
## Couleur de l'anneau : l'encre sur un écran à deux tons, le bleu des alliés
## ou le rouge des ennemis en couleur (Art.color), soutenus pour se voir sur
## l'herbe comme sur le sable.
const FOOTING_COLOR := Palette.INK
const ALLY_FOOTING_COLOR := Color(0.2, 0.45, 1.0)
const ENEMY_FOOTING_COLOR := Color(0.9, 0.15, 0.15)
## Léger balancement au repos : amplitude en pixels et durée d'un aller.
const BOB_HEIGHT := 2.0
const BOB_DURATION := 0.7
## Onde du pion qui joue : durée d'un battement, élargissement en pixels.
const PULSE_DURATION := 0.9
const PULSE_SPREAD := 12.0
const DOWN_TINT := Color(0.45, 0.45, 0.45, 0.75)
const DEAD_TINT := Color(0.3, 0.3, 0.3, 0.6)
const DEAD_MARK_COLOR := Color(0.1, 0.1, 0.1)
## Opacité d'un pion caché.
const GHOST_ALPHA := 0.35

var combatant: Combatant
## Case où le pion est affiché : la vraie, ou la dernière connue s'il est caché.
var cell: Vector2i
var active := false:
	set(value):
		if value != active:
			_set_pulsing(value)
		active = value
		queue_redraw()
## Mis en évidence (survol de sa pastille d'initiative) : anneau blanc.
var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()
## Caché : affiché en transparence.
# Note Godot : `self_modulate` ne teinte que ce nœud ; `modulate` sert aux
# clignotements et à l'assombrissement, sans se mélanger à la transparence.
var ghost := false:
	set(value):
		ghost = value
		self_modulate = Color(1, 1, 1, GHOST_ALPHA) if value else Color.WHITE

## PV exacts sur la barre. Faux pour un ennemi quand le réglage « PV
## ennemis exacts » est décoché : la barre montre alors son état (voir
## HealthStatus).
var exact_hp := true:
	set(value):
		exact_hp = value
		queue_redraw()

## Étiquette au-dessus du pion (vue tactique) : nom et PV ou état. Vide :
## rien.
var label_text := "":
	set(value):
		label_text = value
		queue_redraw()

## Étiquette sous le pion plutôt qu'au-dessus (pion de la rangée du haut :
## au-dessus, elle passerait sous la barre d'initiative).
var label_below := false:
	set(value):
		label_below = value
		queue_redraw()

## Effets en cours, affichés en pictogrammes au-dessus du pion.
var conditions: Array[StringName] = []:
	set(value):
		conditions = value
		queue_redraw()

## Teinte de repos, que le clignotement retrouve ensuite.
var _rest_tint := Color.WHITE
## PV affichés par la barre : ils rejoignent les vrais PV en douceur.
var _shown_hp := 0.0:
	set(value):
		_shown_hp = value
		queue_redraw()
var _hp_tween: Tween
## Décalage vertical du balancement.
var _bob := 0.0:
	set(value):
		_bob = value
		queue_redraw()
## Onde qui s'élargit sous le pion qui joue, de 0 à 1 et recommence.
var _pulse := 0.0:
	set(value):
		_pulse = value
		queue_redraw()
var _pulse_tween: Tween


func _ready() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(self, "_bob", -BOB_HEIGHT, BOB_DURATION).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "_bob", 0.0, BOB_DURATION).set_trans(Tween.TRANS_SINE)


func _set_pulsing(enabled: bool) -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
		_pulse_tween = null
	_pulse = 0.0
	if enabled:
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(self, "_pulse", 1.0, PULSE_DURATION).from(0.0)


func setup(p_combatant: Combatant, p_cell: Vector2i, center: Vector2) -> void:
	combatant = p_combatant
	cell = p_cell
	position = center
	_shown_hp = combatant.hp


## Rafraîchit l'affichage après un changement : la barre de PV glisse vers
## les PV actuels.
func refresh() -> void:
	queue_redraw()
	if combatant == null or is_equal_approx(_shown_hp, float(combatant.hp)):
		return
	if _hp_tween != null:
		_hp_tween.kill()
	_hp_tween = create_tween()
	(
		_hp_tween
		. tween_property(self, "_shown_hp", float(combatant.hp), HP_BAR_DURATION * Settings.pace())
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


## Déplacement case par case le long des points donnés. Les durées des
## animations suivent la vitesse des combats (Settings.pace).
##
## Note Godot : un Tween anime une propriété dans le temps. `await` sur son
## signal `finished` suspend la fonction jusqu'à la fin de l'animation, un
## peu comme une promesse qu'on attend.
func move_along(points: Array[Vector2]) -> void:
	for point in points:
		stepped.emit()
		var tween := create_tween()
		tween.tween_property(self, "position", point, STEP_DURATION * Settings.pace())
		await tween.finished


## Petit élan vers la cible, puis retour.
func lunge(toward: Vector2) -> void:
	var origin := position
	var tween := create_tween()
	tween.tween_property(self, "position", origin.lerp(toward, 0.35), 0.1 * Settings.pace())
	tween.tween_property(self, "position", origin, 0.12 * Settings.pace())
	await tween.finished


## Clignotement rouge quand le pion est touché.
func flash() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.6, 0.5, 0.5), 0.08 * Settings.pace())
	tween.tween_property(self, "modulate", _rest_tint, 0.15 * Settings.pace())
	await tween.finished
	refresh()


## Le pion s'éteint quand le combattant tombe inconscient.
func fall() -> void:
	await _tint_to(DOWN_TINT)


## Le pion se rallume quand le combattant reprend connaissance.
func rise() -> void:
	await _tint_to(Color.WHITE)


## Le pion s'assombrit et se barre quand le combattant meurt.
func die() -> void:
	await _tint_to(DEAD_TINT)
	queue_redraw()


## Anneau aplati sous les pieds : lisse pour un allié, dentelé pour un
## ennemi, pour que le camp se lise sans la couleur ; plus épais pendant son
## tour, avec une onde qui s'élargit pour qu'on le trouve d'un coup d'œil.
func _draw_footing() -> void:
	var playing := active and not combatant.is_down()
	var teeth := combatant.side != Combatant.Side.PLAYER
	if playing:
		var wave := Color(ACTIVE_RING_COLOR, 0.8 * (1.0 - _pulse))
		draw_polyline(_footing(FOOTING_RADIUS + PULSE_SPREAD * _pulse, false), wave, 2.0)
	var ring := ACTIVE_RING_COLOR if playing else side_color(teeth)
	if highlighted:
		ring = HIGHLIGHT_COLOR
	draw_polyline(_footing(FOOTING_RADIUS, teeth), ring, 4.0 if playing or highlighted else 2.0)


## Couleur de la marque d'un camp, reprise par la pastille et le bandeau.
static func side_color(enemy: bool) -> Color:
	if not Art.color:
		return FOOTING_COLOR
	return ENEMY_FOOTING_COLOR if enemy else ALLY_FOOTING_COLOR


## Contour de l'anneau sous les pieds.
static func _footing(radius: float, teeth: bool) -> PackedVector2Array:
	return side_mark(Vector2(0, FOOTING_Y), radius, FOOTING_SQUASH, teeth, FOOTING_TEETH, FOOTING_TOOTH_DEPTH)


## Marque d'un camp : une ellipse (aplatie par `squash`), dentelée pour un
## ennemi, un point sur deux sortant le long de sa normale, de la même
## profondeur tout autour. Le pion la porte sous ses pieds ; la pastille
## d'initiative et le bandeau de tour la reprennent, en petit.
static func side_mark(
	center: Vector2, radius: float, squash: float, teeth: bool, count: int, depth: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count * 2 + 1:
		var angle := TAU * i / (count * 2)
		var point := center + Vector2(cos(angle) * radius, sin(angle) * radius * squash)
		if teeth and i % 2 == 1:
			point += Vector2(cos(angle) * squash, sin(angle)).normalized() * depth
		points.append(point)
	return points


func _tint_to(tint: Color) -> void:
	_rest_tint = tint
	var tween := create_tween()
	tween.tween_property(self, "modulate", tint, 0.3 * Settings.pace())
	await tween.finished


func _draw() -> void:
	if combatant == null:
		return
	var font := ThemeDB.fallback_font
	var sprite := Art.texture(combatant.definition.sprite)
	if sprite != null:
		_draw_footing()
		var standing := not combatant.is_down()
		var rect := Rect2(
			Vector2(-SPRITE_SIZE / 2.0, -SPRITE_SIZE / 2.0 - SPRITE_LIFT + (_bob if standing else 0.0)),
			Vector2.ONE * SPRITE_SIZE
		)
		if not standing:
			# Inconscient ou mort : le personnage est couché.
			draw_set_transform(Vector2(0, 8), PI / 2.0)
			rect.position = Vector2(-SPRITE_SIZE / 2.0, -SPRITE_SIZE / 2.0)
		draw_texture_rect(sprite, rect, false)
		draw_set_transform(Vector2.ZERO)
	else:
		if active and not combatant.is_down():
			draw_arc(Vector2.ZERO, RADIUS + 5.0, 0.0, TAU, 48, ACTIVE_RING_COLOR, 3.0)
		draw_circle(Vector2.ZERO, RADIUS, Palette.INK)
		# Deux lettres pour distinguer Guerrier (Gu) et Gobelin (Go).
		var initial := combatant.display_name.left(2)
		var text_size := font.get_string_size(initial, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
		draw_string(
			font,
			Vector2(-text_size.x / 2.0, text_size.y / 3.0),
			initial,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			20,
			Palette.PAPER
		)

	var ratio := HitPoints.fraction(_shown_hp, combatant.definition.max_hp)
	if not exact_hp:
		var status := (
			HealthStatus.Status.DOWN
			if combatant.dead
			else HealthStatus.of(roundi(_shown_hp), combatant.definition.max_hp)
		)
		ratio = HealthStatus.bar_fraction(status)
	var bar := Rect2(Vector2(-RADIUS, RADIUS + 4.0), Vector2(RADIUS * 2.0, 4.0))
	draw_rect(bar, HP_BACK_COLOR)
	draw_rect(bar, HP_COLOR, false, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), HP_COLOR)

	# Numéro en bas à gauche, pour distinguer deux combattants de même fiche.
	if combatant.number > 0:
		var number := str(combatant.number)
		var number_center := Vector2(-RADIUS + 2.0, RADIUS - 6.0)
		draw_circle(number_center, BADGE_RADIUS, Palette.PAPER)
		draw_arc(number_center, BADGE_RADIUS, 0.0, TAU, 24, Palette.INK, 2.0)
		var number_size := font.get_string_size(number, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)
		draw_string(
			font,
			number_center + Vector2(-number_size.x / 2.0, 5.0),
			number,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1,
			14,
			Palette.INK
		)

	# Pictogrammes des effets en haut à droite, de droite à gauche.
	var corner := Vector2(RADIUS + 4.0 - EFFECT_SIZE, -RADIUS - 8.0)
	for id in conditions:
		var icon := Icons.effect(id)
		if icon == null:
			continue
		var tile := Rect2(corner, Vector2.ONE * EFFECT_SIZE)
		draw_rect(tile.grow(EFFECT_PADDING), Palette.PAPER)
		draw_texture_rect(icon, tile, false)
		corner.x -= EFFECT_SIZE + EFFECT_PADDING * 2.0 + 1.0

	if not label_text.is_empty():
		var label_size := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, LABEL_FONT_SIZE)
		var origin := Vector2(-label_size.x / 2.0, RADIUS + 26.0 if label_below else -RADIUS - 12.0)
		draw_rect(Rect2(origin + Vector2(-4, -label_size.y + 4), label_size + Vector2(8, 2)), Color(0, 0, 0, 0.7))
		draw_string(font, origin, label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, LABEL_FONT_SIZE, Color.WHITE)

	if combatant.dead:
		var arm := RADIUS * 0.7
		draw_line(Vector2(-arm, -arm), Vector2(arm, arm), DEAD_MARK_COLOR, 4.0)
		draw_line(Vector2(-arm, arm), Vector2(arm, -arm), DEAD_MARK_COLOR, 4.0)
