## Grille de combat : sol et obstacles en tuiles, surlignage des cases
## atteignables et aperçu du chemin. Ne connaît aucune règle : on lui dit quoi
## dessiner.
##
## Note Godot : un Node2D dessine dans `_draw()`, appelée par le moteur quand
## on demande `queue_redraw()`. C'est du dessin immédiat, sans fichier image.
## Les tuiles, elles, sont des TileMapLayer : une grille de petites images
## prises dans une planche (`assets/tiles/board.png`, tuiles de 32 px
## affichées ×2 dans une case de 64, comme les pions).
class_name BoardView
extends Node2D

## Émis au clic sur une case de la grille.
signal cell_clicked(cell: Vector2i)
## Émis quand la souris change de case (`CombatState.NO_CELL` hors de la grille).
signal cell_hovered(cell: Vector2i)
## Clic droit sur une case : la fiche du combattant qui s'y trouve.
signal cell_right_clicked(cell: Vector2i)

## Taille d'une case au plus, en pixels de la base 1280×720 : celle pour
## laquelle les tuiles et les pions sont dessinés (32 px affichés ×2). Une
## carte qui ne tient pas dans la place réservée au plateau prend des cases
## de moitié (`fit`), pour que leurs pixels restent égaux.
const MAX_CELL_SIZE := 64

## Planche de tuiles et taille d'une tuile dans la planche : une rangée par
## décor (EncounterDef.SCENERIES), dans l'ordre ; dans chaque rangée, les
## mêmes rôles aux mêmes colonnes. Les coordonnées ci-dessous sont celles de
## la forêt, la première rangée.
const TILES: Texture2D = preload("res://assets/tiles/board.png")
const TILE_SIZE := 32
## Sol : nu, herbe rase, herbe (coordonnées dans la planche).
const FLOOR_TILES: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
## Obstacles : sapin, arbre, feuillu.
const OBSTACLE_TILES: Array[Vector2i] = [Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)]
## Terrain difficile : broussailles.
const UNDERGROWTH_TILE := Vector2i(6, 0)
## Murets : un tronçon horizontal, un tronçon vertical.
const WALL_H_TILE := Vector2i(7, 0)
const WALL_V_TILE := Vector2i(8, 0)

## Grille : une croix à chaque coin de case, à la place de traits continus
## que la trame effacerait. Longueur d'un bras et épaisseur, en pixels.
const GRID_COLOR := Palette.INK
const GRID_ARM := 4.0
const GRID_WIDTH := 2.0
const REACHABLE_COLOR := Color(0.3, 0.55, 0.95, 0.28)
const ATTACKABLE_COLOR := Color(0.95, 0.3, 0.25, 0.35)
const PATH_COLOR := Color(0.55, 0.8, 1.0, 0.9)
## Chemin qui provoque une attaque d'opportunité.
const PATH_WARNING_COLOR := Color(1.0, 0.4, 0.3, 0.95)
## Hachures des cases attaquables : une forme en plus de la couleur, pour
## qui distingue mal le rouge.
const HATCH_COLOR := Color(1.0, 0.55, 0.5, 0.7)
const HATCH_SPACING := 12.0
const HOVER_COLOR := Color(1, 1, 1, 0.6)
## Zone de menace (attaque d'opportunité) : un cadre en dents de scie,
## comme l'anneau d'un ennemi, pour qu'elle se lise sans le rouge (taille
## d'une dent en pixels).
const THREAT_COLOR := Color(1.0, 0.35, 0.3, 0.85)
const THREAT_FILL_COLOR := Color(1.0, 0.35, 0.3, 0.15)
const THREAT_TOOTH := 8.0
## Ligne de tir vers la cible visée, et bouclier sur la case qui l'abrite.
const AIM_COLOR := Color(1.0, 0.9, 0.55, 0.85)
const AIM_DASH := 10.0
const SHIELD_COLOR := Palette.GOLD
const SHIELD_TEXT_COLOR := Color(0.16, 0.11, 0.06)
## Aperçus d'une action survolée : portée de Foncer (cadre en pointillés),
## cases pour se cacher (pictogramme Caché), combattants concernés
## (anneau).
const REACH_PREVIEW_COLOR := Color(0.55, 0.8, 1.0, 0.22)
const REACH_PREVIEW_BORDER := Color(0.6, 0.85, 1.0, 0.7)
const HIDING_COLOR := Color(0.45, 0.3, 0.75, 0.35)
const HIDING_BORDER := Color(0.75, 0.6, 1.0, 0.85)
const RING_COLOR := Palette.GOLD
## Zone d'un sort (visée, puis le sort qui part) : un fond, un semis de
## points et un contour épais, des formes en plus de la couleur.
const AREA_COLOR := Color(1.0, 0.6, 0.25, 0.3)
const AREA_DOT_COLOR := Color(1.0, 0.75, 0.4, 0.9)
const AREA_BORDER_COLOR := Palette.GOLD
const AREA_BORDER_WIDTH := 4.0
const AREA_DOTS := 4
## Cible ou destination annoncée par un combattant de l'ordinateur.
const INTENT_COLOR := Palette.DANGER
## Vue tactique : chaque case colorée selon ce qu'elle est.
const TACTICAL_OBSTACLE_COLOR := Color(0.05, 0.05, 0.08, 0.6)
const TACTICAL_WALL_COLOR := Color(1.0, 0.85, 0.3, 0.3)
const TACTICAL_WALL_BORDER := Color(1.0, 0.85, 0.3, 0.9)
const TACTICAL_DIFFICULT_COLOR := Color(0.65, 0.4, 0.15, 0.35)
const TACTICAL_DIFFICULT_BORDER := Color(0.85, 0.55, 0.25, 0.9)
const TACTICAL_TAG_SIZE := 16
## Coût du trajet, écrit sur la case d'arrivée.
## Objets au sol : l'image de chacun (ItemDef.ground_icon).
const ITEM_SIZE := 28.0
const BOW_COLOR := Color(0.62, 0.42, 0.22)

const COST_FONT_SIZE := 26
const COST_OUTLINE := 6

var grid_size: Vector2i
## Taille d'une case pour cette carte et cette place (voir `fit`).
var cell_size := MAX_CELL_SIZE
var blocked_cells: Array[Vector2i] = []
var low_walls: Array[Vector2i] = []
var difficult_cells: Array[Vector2i] = []
## Rangée de la planche : le décor de la rencontre.
var scenery_row := 0
## Cases où le combattant actif peut aller (affichées en bleu).
var reachable: Dictionary[Vector2i, int] = {}:
	set(value):
		reachable = value
		queue_redraw()
## Cases des ennemis attaquables (affichées en rouge).
var attackable: Array[Vector2i] = []:
	set(value):
		attackable = value
		queue_redraw()
## Chemin prévu au survol (case de départ exclue).
var path_preview: Array[Vector2i] = []:
	set(value):
		path_preview = value
		queue_redraw()
## Le chemin prévu provoque-t-il une attaque d'opportunité ?
var path_warning := false:
	set(value):
		path_warning = value
		queue_redraw()

## Coût du trajet prévu, écrit sur sa dernière case (0 : rien).
var path_cost := 0:
	set(value):
		path_cost = value
		queue_redraw()
## Zones de menace à montrer (les cases que l'on quitterait au risque d'une
## attaque d'opportunité).
var threat_preview: Array[Vector2i] = []:
	set(value):
		threat_preview = value
		queue_redraw()
## Ligne de tir : [case de l'attaquant, case de la cible], ou vide.
var aim: Array[Vector2i] = []:
	set(value):
		aim = value
		queue_redraw()
## Cases qui abritent la cible visée (murets, créatures) : un bouclier +2.
var cover_marks: Array[Vector2i] = []:
	set(value):
		cover_marks = value
		queue_redraw()

## Aperçu de Foncer : les cases en plus que l'action rendrait atteignables.
var reach_preview: Array[Vector2i] = []:
	set(value):
		reach_preview = value
		queue_redraw()
## Aperçu de Se cacher : cases hors de vue de tous les ennemis.
var hiding_preview: Array[Vector2i] = []:
	set(value):
		hiding_preview = value
		queue_redraw()
## Combattants concernés par l'action survolée : un anneau sur leur case.
var ring_cells: Array[Vector2i] = []:
	set(value):
		ring_cells = value
		queue_redraw()
## Cibles possibles de la visée en cours (fléchettes de Projectile magique) :
## le même anneau, mais à part des aperçus, que le survol du menu
## efface.
var aim_cells: Array[Vector2i] = []:
	set(value):
		aim_cells = value
		queue_redraw()
## Zone d'un sort : celle que l'on vise, puis celle du sort lancé.
var area_cells: Array[Vector2i] = []:
	set(value):
		area_cells = value
		queue_redraw()
## Ce que vise l'ordinateur avant d'agir (sa cible, sa destination) : un
## anneau épais, à part des aperçus du joueur.
var intent_cells: Array[Vector2i] = []:
	set(value):
		intent_cells = value
		queue_redraw()
## Zones de menace montrées éteintes (aperçu de Se désengager).
var threats_faded := false:
	set(value):
		threats_faded = value
		queue_redraw()

## Vue tactique (touche Alt maintenue) : nature des cases et zones de menace
## de tous les ennemis (`tactical_threats`).
var tactical := false:
	set(value):
		tactical = value
		queue_redraw()
var tactical_threats: Array[Vector2i] = []:
	set(value):
		tactical_threats = value
		queue_redraw()

## Objets au sol : case → objets posés là (ItemDef).
var ground_items: Dictionary[Vector2i, Array] = {}:
	set(value):
		ground_items = value
		if _items_layer != null:
			_items_layer.queue_redraw()
## Visée d'une sphère (Sommeil) : le survol suit aussi le coin de case le
## plus proche du pointeur (voir `corner_toward`).
var tracks_corners := false
## Calque des armes au sol, au-dessus des pions : une épée lâchée par un
## combattant à terre reste visible.
var _items_layer: Node2D

var _hovered := CombatState.NO_CELL
var _hovered_corner := CombatState.NO_CELL
## Vrai entre l'arrivée d'un mouvement de souris et son passage au plateau :
## si l'interface l'a gardé pour elle, la souris a quitté le plateau.
var _motion_pending := false
## Couches de tuiles déjà créées (le sol, puis les obstacles).
var _layer_count := 0
## Planche des tuiles du plateau, qui suit les dessins de la palette (Art).
var _tile_source: TileSetAtlasSource


func setup(encounter: EncounterDef) -> void:
	grid_size = encounter.grid_size
	blocked_cells = encounter.blocked_cells
	low_walls = encounter.low_walls
	difficult_cells = encounter.difficult_cells
	scenery_row = maxi(EncounterDef.SCENERIES.find(encounter.scenery), 0)
	_build_tiles()
	if _items_layer == null:
		# Note Godot : les enfants d'un Node2D se dessinent après lui, dans
		# l'ordre ; ajouté en dernier, ce calque passe au-dessus des pions.
		# Son signal `draw` permet de dessiner dedans depuis ce script.
		_items_layer = Node2D.new()
		_items_layer.name = "GroundItems"
		add_child(_items_layer)
		_items_layer.draw.connect(_on_items_layer_draw)
	queue_redraw()


## Taille des cases qui fait tenir une grille dans une place donnée :
## MAX_CELL_SIZE (tuiles et pions ×2) ou sa moitié (×1), pour que leurs
## pixels restent égaux. Une carte qui ne tient pas même en demi-cases prend
## la plus grande taille entière qui tient, en attendant le défilement prévu
## pour les grandes cartes.
static func fitted_cell_size(area: Vector2, grid: Vector2i) -> int:
	if grid.x <= 0 or grid.y <= 0:
		return MAX_CELL_SIZE
	var fitted := floori(minf(area.x / grid.x, area.y / grid.y))
	for size: int in [MAX_CELL_SIZE, MAX_CELL_SIZE / 2]:
		if fitted >= size:
			return size
	return maxi(fitted, 1)


## Ajuste le plateau à la place qui lui est réservée (un rectangle dans le
## repère de l'écran) : taille des cases, puis plateau centré. Rend vrai si la
## taille des cases a changé (les pions sont alors à replacer).
func fit(area: Rect2) -> bool:
	var size := fitted_cell_size(area.size, grid_size)
	var changed := size != cell_size
	cell_size = size
	position = (area.position + (area.size - Vector2(grid_size * cell_size)) / 2.0).floor()
	for child in get_children():
		if child is TileMapLayer:
			(child as TileMapLayer).scale = Vector2.ONE * (cell_size / float(TILE_SIZE))
	queue_redraw()
	return changed


## Échelle des pions, dessinés pour une case de MAX_CELL_SIZE.
func token_scale() -> Vector2:
	return Vector2.ONE * (cell_size / float(MAX_CELL_SIZE))


## Sol et obstacles. Le choix de la tuile dépend seulement de la case : le
## même combat a toujours le même décor.
func _build_tiles() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var source := TileSetAtlasSource.new()
	_tile_source = source
	source.texture = Art.variant(TILES)
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for coords: Vector2i in FLOOR_TILES + OBSTACLE_TILES + [UNDERGROWTH_TILE, WALL_H_TILE, WALL_V_TILE]:
		source.create_tile(_in_scenery(coords))
	tile_set.add_source(source, 0)

	var floor_layer := _make_layer(tile_set, "Floor")
	var obstacle_layer := _make_layer(tile_set, "Obstacles")
	for x in grid_size.x:
		for y in grid_size.y:
			var cell := Vector2i(x, y)
			var variant := _variant(cell)
			floor_layer.set_cell(cell, 0, _in_scenery(_floor_tile(variant)))
			if difficult_cells.has(cell):
				floor_layer.set_cell(cell, 0, _in_scenery(FLOOR_TILES[0]))
				obstacle_layer.set_cell(cell, 0, _in_scenery(UNDERGROWTH_TILE))
			elif blocked_cells.has(cell):
				obstacle_layer.set_cell(cell, 0, _in_scenery(OBSTACLE_TILES[variant % OBSTACLE_TILES.size()]))
			elif low_walls.has(cell):
				obstacle_layer.set_cell(cell, 0, _in_scenery(_wall_tile(cell)))


## Les tuiles et les objets au sol passent aux dessins de la palette (Art).
func on_palette_changed() -> void:
	if _tile_source != null:
		_tile_source.texture = Art.variant(TILES)
	if _items_layer != null:
		_items_layer.queue_redraw()


## Une tuile de la forêt (les coordonnées ci-dessus), dans la rangée du
## décor de la rencontre.
func _in_scenery(coords: Vector2i) -> Vector2i:
	return Vector2i(coords.x, scenery_row)


## Sol d'une case : nu huit fois sur dix, sinon de l'herbe rase, plus
## rarement de l'herbe.
static func _floor_tile(variant: int) -> Vector2i:
	if variant % 10 < 8:
		return FLOOR_TILES[0]
	return FLOOR_TILES[1] if variant % 10 < 9 else FLOOR_TILES[2]


## Tuile d'un muret, dans le sens de ses voisins : vertical si un muret est
## au-dessus ou en dessous, horizontal sinon.
func _wall_tile(cell: Vector2i) -> Vector2i:
	if low_walls.has(cell + Vector2i.UP) or low_walls.has(cell + Vector2i.DOWN):
		return WALL_V_TILE
	return WALL_H_TILE


# Note Godot : `show_behind_parent` dessine ce nœud sous le dessin de son
# parent : les surlignages du plateau restent au-dessus de l'herbe.
func _make_layer(tile_set: TileSet, layer_name: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	layer.scale = Vector2.ONE * (cell_size / float(TILE_SIZE))
	layer.show_behind_parent = true
	add_child(layer)
	# Avant les pions (Tokens), après les couches déjà créées.
	move_child(layer, _layer_count)
	_layer_count += 1
	return layer


## Nombre pseudo-aléatoire stable pour une case.
static func _variant(cell: Vector2i) -> int:
	return absi(cell.x * 73856093 ^ cell.y * 19349663) % 97


## Centre d'une case, dans le repère du plateau.
func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) * cell_size + Vector2.ONE * cell_size / 2.0


## Intersection de la grille (le coin haut-gauche de la case de même
## numéro) la plus proche du pointeur, s'il est sur `cell` ; sinon le coin
## haut-gauche de `cell` (un clic simulé, sans pointeur).
func corner_toward(cell: Vector2i) -> Vector2i:
	var local := get_local_mouse_position() / cell_size
	if Vector2i(local.floor()) != cell:
		return cell
	return Vector2i(local.round())


func _cell_under_mouse() -> Vector2i:
	# get_local_mouse_position() tient compte de la position du plateau et
	# de la mise à l'échelle de la fenêtre.
	var cell := Vector2i((get_local_mouse_position() / cell_size).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= grid_size.x or cell.y >= grid_size.y:
		return CombatState.NO_CELL
	return cell


# Note Godot : _unhandled_input ne reçoit que les événements qu'aucun
# contrôle d'interface (bouton, panneau) n'a déjà consommés.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_motion_pending = false
		_hover(_cell_under_mouse(), Vector2i((get_local_mouse_position() / cell_size).round()))
	elif _is_click(event, MOUSE_BUTTON_LEFT):
		var cell := _cell_under_mouse()
		if cell != CombatState.NO_CELL:
			cell_clicked.emit(cell)
	elif _is_click(event, MOUSE_BUTTON_RIGHT):
		var cell := _cell_under_mouse()
		if cell != CombatState.NO_CELL:
			cell_right_clicked.emit(cell)


# Note Godot : _input voit chaque événement avant l'interface. Un mouvement
# que l'interface garde (la souris passe sur un panneau) n'atteint jamais
# _unhandled_input : sans ce relais, la case survolée resterait la dernière
# du plateau, et sa bulle reviendrait au tour suivant.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _motion_pending:
		_motion_pending = true
		_leave_if_motion_taken.call_deferred()


# Note Godot : _notification reçoit aussi les avis de la fenêtre, dont la
# sortie de la souris.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_hover(CombatState.NO_CELL, CombatState.NO_CELL)


func _leave_if_motion_taken() -> void:
	if _motion_pending:
		_motion_pending = false
		_hover(CombatState.NO_CELL, CombatState.NO_CELL)


func _hover(cell: Vector2i, corner: Vector2i) -> void:
	if cell != _hovered or (tracks_corners and corner != _hovered_corner):
		_hovered_corner = corner
		_hovered = cell
		queue_redraw()
		cell_hovered.emit(cell)


func _draw() -> void:
	for x in grid_size.x:
		for y in grid_size.y:
			var cell := Vector2i(x, y)
			var rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
			if reachable.has(cell):
				draw_rect(rect, REACHABLE_COLOR)
			if attackable.has(cell):
				draw_rect(rect, ATTACKABLE_COLOR)
				_draw_hatching(rect)
	_draw_grid()

	if tactical:
		_draw_tactical()

	for cell in reach_preview:
		var reach_rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		draw_rect(reach_rect, REACH_PREVIEW_COLOR)
		_draw_dashed_rect(reach_rect.grow(-4), REACH_PREVIEW_BORDER)
	var hidden_icon := Icons.effect(Effect.HIDDEN)
	for cell in hiding_preview:
		var hiding_rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		draw_rect(hiding_rect, HIDING_COLOR)
		var icon_rect := Rect2(hiding_rect.get_center() - Vector2.ONE * cell_size / 4.0, Vector2.ONE * cell_size / 2.0)
		draw_rect(icon_rect.grow(2), Palette.PAPER)
		draw_texture_rect(hidden_icon, icon_rect, false)

	for cell in threat_preview:
		var threat_rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		if threats_faded:
			# Désengagé : la menace est barrée, en pointillés.
			draw_dashed_line(
				threat_rect.position + Vector2(4, 4), threat_rect.end - Vector2(4, 4), THREAT_COLOR, 2.0, 6.0
			)
			draw_rect(threat_rect.grow(-3), Color(THREAT_COLOR, 0.35), false, 2.0)
			continue
		_draw_threat(threat_rect)
	for cell in area_cells:
		_draw_area_cell(cell)
	for cell in ring_cells + aim_cells:
		draw_arc(cell_center(cell), cell_size * 0.45, 0.0, TAU, 48, RING_COLOR, 3.0)
	for cell in intent_cells:
		draw_arc(cell_center(cell), cell_size * 0.46, 0.0, TAU, 48, INTENT_COLOR, 4.0)
		draw_arc(cell_center(cell), cell_size * 0.38, 0.0, TAU, 48, Color(INTENT_COLOR, 0.5), 2.0)

	for cell in path_preview:
		if path_warning:
			# Une croix en plus de la couleur : le danger se lit sans elle.
			var center := cell_center(cell)
			draw_line(center + Vector2(-6, -6), center + Vector2(6, 6), PATH_WARNING_COLOR, 3.0)
			draw_line(center + Vector2(-6, 6), center + Vector2(6, -6), PATH_WARNING_COLOR, 3.0)
		else:
			draw_circle(cell_center(cell), 6.0, PATH_COLOR)

	if path_cost > 0 and not path_preview.is_empty():
		_draw_centered_text(cell_center(path_preview.back()), str(path_cost), COST_FONT_SIZE, Color.WHITE)

	if aim.size() == 2:
		draw_dashed_line(cell_center(aim[0]), cell_center(aim[1]), AIM_COLOR, 2.0, AIM_DASH)
	for cell in cover_marks:
		_draw_shield(cell_center(cell))

	if _hovered != CombatState.NO_CELL:
		draw_rect(Rect2(Vector2(_hovered) * cell_size, Vector2.ONE * cell_size).grow(-2), HOVER_COLOR, false, 2.0)


## Croix aux coins des cases ; au bord du plateau, seuls les bras tournés
## vers l'intérieur : le contour se lit en équerres.
func _draw_grid() -> void:
	var board := Rect2(Vector2.ZERO, Vector2(grid_size * cell_size))
	for x in grid_size.x + 1:
		for y in grid_size.y + 1:
			var corner := Vector2(x, y) * cell_size
			var left := maxf(corner.x - GRID_ARM, board.position.x)
			var right := minf(corner.x + GRID_ARM, board.end.x)
			var top := maxf(corner.y - GRID_ARM, board.position.y)
			var bottom := minf(corner.y + GRID_ARM, board.end.y)
			draw_rect(
				Rect2(left, corner.y - GRID_WIDTH / 2.0, right - left, GRID_WIDTH).intersection(board), GRID_COLOR
			)
			draw_rect(Rect2(corner.x - GRID_WIDTH / 2.0, top, GRID_WIDTH, bottom - top).intersection(board), GRID_COLOR)


## Objets au sol, dans le coin bas gauche de leur case, au-dessus du pion
## (ils n'en cachent que le coin), décalés s'ils sont plusieurs.
func _on_items_layer_draw() -> void:
	var layer := _items_layer
	for cell: Vector2i in ground_items:
		var items: Array = ground_items[cell]
		var corner := Vector2(cell) * cell_size + Vector2(-2, cell_size - ITEM_SIZE + 2)
		for i in mini(items.size(), 3):
			var at := Rect2(corner + Vector2(i * 9, 0), Vector2.ONE * ITEM_SIZE)
			var item: ItemDef = items[i]
			if item.ground_icon != null:
				layer.draw_texture_rect(Art.texture(item.ground_icon), at, false)
			else:
				# Pas d'image (l'arc) : un arc tracé.
				var center := at.get_center()
				var radius := ITEM_SIZE * 0.35
				layer.draw_arc(center, radius, -PI * 0.75, PI * 0.75, 12, BOW_COLOR, 3.0)
				layer.draw_line(
					center + Vector2.from_angle(-PI * 0.75) * radius,
					center + Vector2.from_angle(PI * 0.75) * radius,
					Color.WHITE,
					1.0
				)
		if items.size() > 3:
			layer.draw_string(
				ThemeDB.fallback_font,
				corner + Vector2(ITEM_SIZE + 18, ITEM_SIZE * 0.7),
				"×%d" % items.size(),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				14,
				Color.WHITE
			)


## Vue tactique : arbres assombris, palissades dorées « +2 », broussailles
## « x2 », et les zones de menace en rouge. Des marques en plus des
## couleurs, pour qui les distingue mal.
func _draw_tactical() -> void:
	for cell in blocked_cells:
		var rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		draw_rect(rect, TACTICAL_OBSTACLE_COLOR)
		draw_line(rect.position + Vector2(10, 10), rect.end - Vector2(10, 10), Color(0, 0, 0, 0.7), 3.0)
		draw_line(
			Vector2(rect.end.x - 10, rect.position.y + 10),
			Vector2(rect.position.x + 10, rect.end.y - 10),
			Color(0, 0, 0, 0.7),
			3.0
		)
	for cell in low_walls:
		_draw_tagged_cell(cell, TACTICAL_WALL_COLOR, TACTICAL_WALL_BORDER, "+%d" % Cover.HALF_COVER_BONUS)
	for cell in difficult_cells:
		_draw_tagged_cell(cell, TACTICAL_DIFFICULT_COLOR, TACTICAL_DIFFICULT_BORDER, "x2")
	for cell in tactical_threats:
		var rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
		_draw_threat(rect)
		_draw_hatching(rect)


func _draw_tagged_cell(cell: Vector2i, fill: Color, border: Color, tag: String) -> void:
	var rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
	draw_rect(rect, fill)
	draw_rect(rect.grow(-2), border, false, 2.0)
	_draw_centered_text(rect.position + Vector2(cell_size - 16, 14), tag, TACTICAL_TAG_SIZE, Color.WHITE)


## Texte centré sur un point, avec un contour sombre pour rester lisible sur
## l'herbe.
func _draw_centered_text(center: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var origin := center + Vector2(-text_size.x / 2.0, text_size.y / 3.0)
	draw_string_outline(
		font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, COST_OUTLINE, Color(0, 0, 0, 0.85)
	)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, color)


## Petit écusson doré « +2 » : cette case abrite la cible (abri partiel).
func _draw_shield(center: Vector2) -> void:
	var half := 13.0
	var points := PackedVector2Array(
		[
			center + Vector2(-half, -half),
			center + Vector2(half, -half),
			center + Vector2(half, 2.0),
			center + Vector2(0, half + 3.0),
			center + Vector2(-half, 2.0),
		]
	)
	draw_colored_polygon(points, SHIELD_COLOR)
	points.append(points[0])
	draw_polyline(points, Color(0, 0, 0, 0.8), 2.0)
	var font := ThemeDB.fallback_font
	var text := "+%d" % Cover.HALF_COVER_BONUS
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
	draw_string(
		font, center + Vector2(-text_size.x / 2.0, 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, SHIELD_TEXT_COLOR
	)


## Case menacée : un fond léger et un cadre en dents de scie, pointes vers
## l'intérieur.
func _draw_threat(rect: Rect2) -> void:
	draw_rect(rect, THREAT_FILL_COLOR)
	draw_polyline(sawtooth(rect.grow(-3), THREAT_TOOTH), THREAT_COLOR, 2.0)


## Contour en dents de scie d'un rectangle, dents tournées vers l'intérieur,
## de la largeur `tooth` (ajustée pour tomber juste sur chaque côté).
static func sawtooth(rect: Rect2, tooth: float) -> PackedVector2Array:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)
	]
	var points := PackedVector2Array([corners[0]])
	for side in 4:
		var start := corners[side]
		var end := corners[(side + 1) % 4]
		var inward := (end - start).orthogonal().normalized() * -tooth / 2.0
		var count := maxi(1, roundi(start.distance_to(end) / tooth))
		for i in count:
			var middle := start.lerp(end, (i + 0.5) / count)
			points.append(middle + inward)
			points.append(start.lerp(end, (i + 1.0) / count))
	return points


## Cadre en pointillés.
func _draw_dashed_rect(rect: Rect2, color: Color) -> void:
	var corners: Array[Vector2] = [
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)
	]
	for side in 4:
		draw_dashed_line(corners[side], corners[(side + 1) % 4], color, 2.0, 6.0)


## Hachures diagonales dans une case : des segments x + y = constante,
## coupés aux bords de la case.
func _draw_hatching(rect: Rect2) -> void:
	var offset := HATCH_SPACING
	while offset < rect.size.x * 2.0:
		var start := Vector2(minf(offset, rect.size.x), maxf(offset - rect.size.x, 0.0))
		var end := Vector2(maxf(offset - rect.size.y, 0.0), minf(offset, rect.size.y))
		draw_line(rect.position + start, rect.position + end, HATCH_COLOR, 1.5)
		offset += HATCH_SPACING


## Case d'une zone de sort : un fond, un semis de points en quinconce, et le
## contour de la zone sur les côtés qui la bordent.
func _draw_area_cell(cell: Vector2i) -> void:
	var rect := Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size)
	draw_rect(rect, AREA_COLOR)
	var step := rect.size.x / AREA_DOTS
	for row in AREA_DOTS:
		for column in AREA_DOTS:
			var shift := 0.25 if row % 2 == 0 else 0.75
			draw_circle(rect.position + Vector2((column + shift) * step, (row + 0.5) * step), 2.0, AREA_DOT_COLOR)
	var inset := AREA_BORDER_WIDTH / 2.0
	var inner := rect.grow(-inset)
	var corners: Array[Vector2] = [
		inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)
	]
	var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for i in sides.size():
		if not area_cells.has(cell + sides[i]):
			draw_line(corners[i], corners[(i + 1) % 4], AREA_BORDER_COLOR, AREA_BORDER_WIDTH)


## Vrai pour un appui du bouton `button` de la souris.
func _is_click(event: InputEvent, button: MouseButton) -> bool:
	var mouse := event as InputEventMouseButton
	return mouse != null and mouse.pressed and mouse.button_index == button
