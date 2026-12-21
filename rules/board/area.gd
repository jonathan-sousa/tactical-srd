## Zones d'effet sur la grille (SRD 5.2.1 « Areas of Effect ») : les cases
## couvertes par un cône ou un cube qui part d'un lanceur, dans l'une des
## huit directions de la grille.
##
## Le SRD décrit les zones dans l'espace, pas sur une grille. Choix du jeu
## (voir docs/rules-deviations.md), d'après la règle de la demi-case du
## guide du MJ 2024 : une case est dans la zone si la moitié au moins de sa
## surface y est. La zone part du bord de la case du lanceur : du milieu
## d'un côté droit devant, d'un coin en diagonale. La case du lanceur n'en
## fait jamais partie (« the point of origin isn't included »).
##
## - Cône : « A Cone's width at any point along its length is equal to that
##   point's distance from the point of origin » : un triangle de la
##   longueur du cône, aussi large au bout que long.
## - Cube : « A Cube's point of origin lies anywhere on a face of the Cubic
##   effect » : droit devant, le lanceur est au milieu d'une face ; en
##   diagonale, au coin du cube.
##
## - Sphère : « You select a Sphere's point of origin, and the Sphere
##   extends outward from that point » : centrée sur une intersection de la
##   grille (guide du MJ 2024, « Areas of Effect » sur une grille), le rayon
##   donné ; une sphère de 5 ft de rayon prend les quatre cases autour.
##
## Ces fonctions ne voient que la géométrie : la ligne de vue (un abri
## total arrête la zone) et les bords du plateau sont l'affaire de
## AreaSpells.
class_name Area
extends RefCounted

enum Shape { CONE, CUBE, SPHERE }

## Les huit directions, dans le sens des aiguilles d'une montre à partir de
## l'est (y croît vers le bas, comme à l'écran).
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, 1),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
]

## Une case est dans la zone à partir de la moitié de sa surface ; la marge
## garde les moitiés exactes malgré les arrondis.
const HALF_CELL := 0.5 - 0.000001
## Côtés du polygone qui approche le cercle d'une sphère.
const SPHERE_SIDES := 64


## Cases couvertes par une zone `shape` de `size_feet` qui part de `origin`
## vers `direction` (l'une de DIRECTIONS), sans la case `origin`.
static func cells(shape: Shape, size_feet: int, origin: Vector2i, direction: Vector2i) -> Array[Vector2i]:
	assert(DIRECTIONS.has(direction), "direction hors de la grille : %s" % direction)
	var polygon := _polygon(shape, float(size_feet) / Movement.FEET_PER_SQUARE, origin, direction)
	var low := Vector2i(polygon[0].floor())
	var high := Vector2i(polygon[0].ceil())
	for point in polygon:
		low = low.min(Vector2i(point.floor()))
		high = high.max(Vector2i(point.ceil()))
	var covered: Array[Vector2i] = []
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var cell := Vector2i(x, y)
			if cell != origin and _area(_clip_to_cell(polygon, cell)) >= HALF_CELL:
				covered.append(cell)
	return covered


## Cases couvertes par une sphère de `radius_feet` de rayon centrée sur
## l'intersection `point` (le coin haut-gauche de la case `point`).
static func sphere_cells(radius_feet: int, point: Vector2i) -> Array[Vector2i]:
	var radius := float(radius_feet) / Movement.FEET_PER_SQUARE
	var polygon := PackedVector2Array()
	for i in SPHERE_SIDES:
		polygon.append(Vector2(point) + Vector2.from_angle(TAU * i / SPHERE_SIDES) * radius)
	var reach := ceili(radius)
	var covered: Array[Vector2i] = []
	for y in range(point.y - reach, point.y + reach):
		for x in range(point.x - reach, point.x + reach):
			var cell := Vector2i(x, y)
			if _area(_clip_to_cell(polygon, cell)) >= HALF_CELL:
				covered.append(cell)
	return covered


## Direction de la grille la plus proche pour aller de `from` vers `to`
## (Vector2i.ZERO si les deux cases sont la même) : le pointeur sur une
## case choisit la direction d'une zone.
static func direction_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	if from == to:
		return Vector2i.ZERO
	var angle := Vector2(to - from).angle()
	var index := posmod(roundi(angle / (PI / 4.0)), DIRECTIONS.size())
	return DIRECTIONS[index]


## Contour de la zone, en cases (la case (x, y) va de x à x + 1). Elle part
## du bord de la case du lanceur : milieu d'un côté ou coin.
static func _polygon(shape: Shape, length: float, origin: Vector2i, direction: Vector2i) -> PackedVector2Array:
	var start := Vector2(origin) + Vector2(0.5, 0.5) + Vector2(direction) * 0.5
	var forward := Vector2(direction).normalized()
	var side := Vector2(-forward.y, forward.x)
	if shape == Shape.CONE:
		var tip := start + forward * length
		return PackedVector2Array([start, tip + side * length / 2.0, tip - side * length / 2.0])
	if direction.x != 0 and direction.y != 0:
		var across := Vector2(direction.x * length, 0.0)
		var down := Vector2(0.0, direction.y * length)
		return PackedVector2Array([start, start + across, start + across + down, start + down])
	var half := side * length / 2.0
	var end := start + forward * length
	return PackedVector2Array([start + half, end + half, end - half, start - half])


## Partie du polygone (convexe) dans la case `cell` : on le coupe par les
## quatre bords de la case, l'un après l'autre (Sutherland-Hodgman).
static func _clip_to_cell(polygon: PackedVector2Array, cell: Vector2i) -> PackedVector2Array:
	var clipped := polygon
	for edge in 4:
		var axis := edge % 2
		var keep_above := edge < 2
		var limit := float(cell[axis]) if keep_above else float(cell[axis] + 1)
		var next := PackedVector2Array()
		for i in clipped.size():
			var a := clipped[i]
			var b := clipped[(i + 1) % clipped.size()]
			var a_in := a[axis] >= limit if keep_above else a[axis] <= limit
			var b_in := b[axis] >= limit if keep_above else b[axis] <= limit
			if a_in:
				next.append(a)
			if a_in != b_in:
				next.append(a.lerp(b, (limit - a[axis]) / (b[axis] - a[axis])))
		clipped = next
		if clipped.is_empty():
			break
	return clipped


## Surface d'un polygone (formule du lacet).
static func _area(polygon: PackedVector2Array) -> float:
	var twice := 0.0
	for i in polygon.size():
		twice += polygon[i].cross(polygon[(i + 1) % polygon.size()])
	return absf(twice) / 2.0
