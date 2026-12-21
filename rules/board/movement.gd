## Se déplacer sur la grille : cases bloquées, traversables ou difficiles
## pour un combattant, chemins et leur coût, cases atteignables, et le
## déplacement case par case (attaques d'opportunité, actions préparées,
## ennemis cachés heurtés, Perception passive). Règles pures sur l'état du
## combat.
class_name Movement
extends RefCounted

const FEET_PER_SQUARE := 5
## Le Ralentissement (maîtrise Slow) retire 10 ft de vitesse, soit 2 cases.
const SLOW_SQUARES := 2


## Vitesse en cases, Ralentissement compris. Nulle pour un combattant
## inconscient, paralysé ou agrippé (conditions Unconscious, Paralyzed et
## Grappled : « Speed 0 »).
static func speed_in_squares(state: CombatState, combatant: Combatant) -> int:
	if combatant.is_helpless() or Grappling.is_grappled(state, combatant):
		return 0
	var count := squares(combatant.definition.speed_feet)
	if Effects.has_effect(state, combatant, Effect.SLOWED):
		count -= SLOW_SQUARES
	return maxi(count, 0)


## Cases entières dans une distance en pieds (une case : 5 ft) ; ce qui
## ne remplit pas une case ne compte pas. Division entière voulue (30 ft / 5
## = 6 cases) : on fait taire l'avertissement de Godot qui signale toute
## division entre deux int.
@warning_ignore("integer_division")
static func squares(feet: int) -> int:
	return feet / FEET_PER_SQUARE


# --- Déplacement restant du tour --------------------------------------------
# Movement est le seul à écrire `state.movement_left` (un test le vérifie) :
# qui cherche ce qui change le déplacement d'un tour n'a que ces fonctions à
# lire.


## Début du tour, ou relevé pendant son tour (20 au jet contre la mort) :
## toute sa vitesse.
static func reset_movement(state: CombatState, combatant: Combatant) -> void:
	state.movement_left = speed_in_squares(state, combatant)


## Foncer : sa vitesse une fois de plus.
static func add_dash(state: CombatState, combatant: Combatant) -> void:
	state.movement_left = movement_after_dash(state, combatant)


## Déplacement qui lui resterait ce tour s'il fonçait maintenant.
static func movement_after_dash(state: CombatState, combatant: Combatant) -> int:
	return state.movement_left + speed_in_squares(state, combatant)


## Cases dépensées (en marchant, en se relevant).
static func spend_movement(state: CombatState, squares: int) -> void:
	state.movement_left -= squares


## Ralenti pendant son tour : 2 cases de moins, jamais sous zéro.
static func slow_movement(state: CombatState) -> void:
	state.movement_left = maxi(state.movement_left - SLOW_SQUARES, 0)


## Agrippé pendant son tour : plus aucun déplacement.
static func stop_movement(state: CombatState) -> void:
	state.movement_left = 0


## Cases que `mover` ne peut pas traverser : celles des ennemis vivants et
## conscients qu'il sait là, et, effrayé, celles qui le rapprocheraient de
## la source de sa peur. Un ennemi caché n'y figure pas : on ignore où il
## est, et on peut le heurter en entrant dans sa case (voir `walk`).
static func blocking_cells(state: CombatState, mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in state.combatants:
		if _is_known_enemy(state, mover, combatant) and not combatant.is_down():
			cells.append(combatant.cell)
	# En traînant une créature agrippée, on ne traverse personne : elle
	# finirait dans la case d'un autre (décision de MJ).
	if not Grappling.grappled_by(state, mover).is_empty():
		cells.append_array(pass_through_cells(state, mover))
	# Effrayé : il ne s'approche pas de la source de sa peur.
	cells.append_array(Conditions.feared_cells(state, mover))
	return cells


## Cases que `mover` traverse sans pouvoir s'y arrêter (SRD « Moving Around
## Other Creatures ») : celles de ses alliés vivants, et celles des ennemis
## neutralisés (Incapacitated : à 0 PV, inconscients).
static func pass_through_cells(state: CombatState, mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in state.combatants:
		if combatant == mover or combatant.dead:
			continue
		if combatant.side == mover.side or (_is_known_enemy(state, mover, combatant) and combatant.is_down()):
			cells.append(combatant.cell)
	return cells


## Cases de créatures qui sont un terrain difficile pour `mover` : « Another
## creature's space is Difficult Terrain for you unless that creature is
## Tiny or your ally ». Parmi les cases qu'il peut traverser, celles des
## ennemis neutralisés (aucune créature Tiny dans le jeu).
static func creature_difficult_cells(state: CombatState, mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in state.combatants:
		if _is_known_enemy(state, mover, combatant) and combatant.is_down():
			cells.append(combatant.cell)
	return cells


static func _is_known_enemy(state: CombatState, mover: Combatant, other: Combatant) -> bool:
	return (
		other != mover
		and not other.dead
		and other.side != mover.side
		and not Stealth.is_hidden_from(state, other, mover)
	)


static func find_path(state: CombatState, mover: Combatant, destination: Vector2i) -> Array[Vector2i]:
	return state.pathfinder.find_path(
		mover.cell,
		destination,
		blocking_cells(state, mover),
		pass_through_cells(state, mover),
		creature_difficult_cells(state, mover),
		step_surcharge(state, mover)
	)


## Coût en cases de `path` pour `mover` (terrain difficile, reptation et
## créature traînée compris).
static func path_cost(state: CombatState, mover: Combatant, path: Array[Vector2i]) -> int:
	return state.pathfinder.path_cost(path, creature_difficult_cells(state, mover), step_surcharge(state, mover))


## Surcoût de chaque case pour `mover` : 1 s'il rampe, 1 de plus s'il
## traîne une créature agrippée (« every foot of movement costs it 1 extra
## foot unless you are Tiny or two or more sizes smaller than it »).
static func step_surcharge(state: CombatState, mover: Combatant) -> int:
	var surcharge := 1 if is_crawling(state, mover) else 0
	for target in Grappling.grappled_by(state, mover):
		var size := target.definition.size
		if size != CharacterDef.Size.TINY and size > mover.definition.size - 2:
			return surcharge + 1
	return surcharge


## À terre, on ne se déplace qu'en rampant, ou en se relevant d'abord (SRD
## « Prone » : « Your only movement options are to crawl or to spend an
## amount of movement equal to half your Speed… to right yourself »).
static func is_crawling(state: CombatState, mover: Combatant) -> bool:
	return Effects.has_effect(state, mover, Effect.PRONE)


## Case de terrain difficile du décor ?
static func is_difficult_terrain(state: CombatState, cell: Vector2i) -> bool:
	return state.pathfinder.is_difficult(cell)


## Cases où le combattant actif peut aller avec son déplacement restant.
static func reachable_cells(state: CombatState) -> Dictionary[Vector2i, int]:
	var mover := state.active()
	return reachable_from(state, mover, mover.cell, state.movement_left)


## Cases où `mover` pourrait finir un déplacement d'au plus `budget` cases
## parti de `from`, avec leur coût.
static func reachable_from(
	state: CombatState, mover: Combatant, from: Vector2i, budget: int
) -> Dictionary[Vector2i, int]:
	return state.pathfinder.reachable_cells(
		from,
		budget,
		blocking_cells(state, mover),
		pass_through_cells(state, mover),
		creature_difficult_cells(state, mover),
		step_surcharge(state, mover)
	)


## Déplace `mover` case par case le long de `path`, en décomptant son
## déplacement. Avant chaque pas qui le ferait sortir de l'allonge d'un
## ennemi capable de réagir, le déplacement s'arrête et une fenêtre de
## réaction s'ouvre (voir ReactionWindow). `already_asked` : combattants
## déjà sollicités pour le premier pas, quand un déplacement reprend.
##
## Chaque pas coûte 1 case, 2 en terrain difficile (voir GridPathfinder).
## On traverse la case d'un allié ou d'un ennemi neutralisé sans pouvoir s'y
## arrêter volontairement. Arrêté de force dans une telle case (heurt, mise
## à terre en chemin), il y reste ; s'il y est encore à la fin de son tour,
## il tombe à terre (voir `advance_turn`).
##
## Une créature qu'il agrippe le suit (« The grappler can drag or carry
## you ») : dès qu'elle n'est plus à son contact, elle prend la case qu'il
## vient de quitter. Ce déplacement forcé ne provoque pas d'attaque
## d'opportunité, et elle ne quitte pas l'allonge de celui qui la traîne.
##
## Règles de MJ sur les cachés (docs/rules-deviations.md) :
## - entrer dans la case d'un ennemi caché le heurte : le déplacement
##   s'arrête sur la case d'avant, et il est trouvé ;
## - un caché qui passe en vue d'un ennemi à la Perception passive
##   suffisante est remarqué sur cette case, et la suite du trajet est vue ;
## - à la fin du déplacement, les cachés que `mover` voit sont trouvés.
static func walk(
	state: CombatState,
	mover: Combatant,
	path: Array[Vector2i],
	already_asked: Array[Combatant] = [],
	spend: bool = true
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var trip := _Trip.new(mover, Stealth.is_hidden(state, mover), Grappling.grappled_by(state, mover))
	var difficult := creature_difficult_cells(state, mover)
	var surcharge := step_surcharge(state, mover)
	for i in path.size():
		var blocker := _hidden_enemy_at(state, mover, path[i])
		if blocker != null:
			events.append_array(trip.flush())
			events.append_array(Stealth.reveal(state, blocker, CombatantRevealedEvent.BUMPED, mover))
			events.append_array(Stealth.reveal_exposed(state, mover))
			return events
		var skip: Array[Combatant] = []
		if i == 0:
			skip = already_asked
		var reactor := OpportunityAttacks.opportunity_reactor(state, mover, mover.cell, path[i], skip)
		if reactor != null:
			events.append_array(trip.flush())
			var asked := skip.duplicate()
			asked.append(reactor)
			var window := ReactionWindow.new(reactor, mover, path.slice(i), asked)
			window.weapon = OpportunityAttacks.opportunity_weapon(state, reactor)
			window.crawling = is_crawling(state, mover)
			window.spend_movement = spend
			state.pending = window
			events.append(ReactionTriggeredEvent.new(reactor, mover))
			return events
		trip.step(path[i])
		if spend:
			spend_movement(state, state.pathfinder.step_cost(path[i], difficult, surcharge))
		if trip.unseen:
			var noticer := Stealth.noticer(state, mover, path[i])
			if noticer != null:
				events.append_array(trip.flush())
				events.append_array(Stealth.reveal(state, mover, CombatantRevealedEvent.NOTICED, noticer))
				trip.unseen = false
		# Action préparée : le pas fini, son déclencheur peut s'être produit.
		var fired := Ready.next_ready_trigger(state)
		if fired != null:
			events.append_array(trip.flush())
			var move: ReactionWindow = null
			if i + 1 < path.size():
				move = ReactionWindow.new(fired.readier, mover, path.slice(i + 1), [])
				move.crawling = is_crawling(state, mover)
				move.spend_movement = spend
			events.append_array(Ready.open_ready_window(state, fired.readier, fired.enemy, move))
			return events
	events.append_array(trip.flush())
	events.append_array(Stealth.reveal_exposed(state, mover))
	return events


## Reprend le déplacement suspendu par `window` une fois la réaction jouée,
## si celui qui se déplaçait tient encore debout. Mis à terre, repoussé ou
## agrippé par la réaction, il s'arrête là où il est : le trajet prévu ne
## tient plus (il garde le déplacement qui lui reste). Si la réaction a mis
## quelqu'un sur le trajet, voir `_detour`.
static func resume_movement(state: CombatState, window: ReactionWindow) -> Array[CombatEvent]:
	if window == null or window.mover.is_down() or state.over:
		return []
	var mover := window.mover
	if (
		mover.cell != window.origin
		or speed_in_squares(state, mover) == 0
		or (is_crawling(state, mover) and not window.crawling)
	):
		return []
	if window.remaining_path.is_empty():
		return []
	var path := window.remaining_path
	if not _is_still_open(state, mover, path):
		path = _detour(state, mover, path, window.spend_movement)
	return walk(state, mover, path, window.asked, window.spend_movement)


## Le trajet prévu est-il toujours praticable : aucune case bloquée (ennemi
## debout qu'il sait là), et une arrivée libre ?
static func _is_still_open(state: CombatState, mover: Combatant, path: Array[Vector2i]) -> bool:
	var blocking := blocking_cells(state, mover)
	for cell in path:
		if blocking.has(cell):
			return false
	return not pass_through_cells(state, mover).has(path.back())


## Trajet bloqué pendant la réaction (une créature s'est mise en travers, ou
## sur la case d'arrivée). Décision de MJ : il cherche un autre chemin vers
## la même case, dans la limite de ce qui lui reste de déplacement (pour un
## déplacement préparé, le coût du trajet prévu). Sans chemin, ou trop long,
## il va aussi loin qu'il peut sur l'un ou l'autre et s'arrête sur la
## dernière case où il a le droit de finir.
static func _detour(state: CombatState, mover: Combatant, planned: Array[Vector2i], spend: bool) -> Array[Vector2i]:
	var budget := state.movement_left if spend else path_cost(state, mover, planned)
	var path := find_path(state, mover, planned.back())
	if path.is_empty():
		path = planned
	var blocking := blocking_cells(state, mover)
	var no_stop := pass_through_cells(state, mover)
	var difficult := creature_difficult_cells(state, mover)
	var surcharge := step_surcharge(state, mover)
	var kept: Array[Vector2i] = []
	var walked: Array[Vector2i] = []
	var cost := 0
	for cell in path:
		cost += state.pathfinder.step_cost(cell, difficult, surcharge)
		if blocking.has(cell) or cost > budget:
			break
		walked.append(cell)
		if not no_stop.has(cell):
			kept.assign(walked)
	return kept


## Ennemi caché de `mover` sur cette case, ou `null`.
static func _hidden_enemy_at(state: CombatState, mover: Combatant, cell: Vector2i) -> Combatant:
	for combatant in state.combatants:
		if not combatant.dead and combatant.cell == cell and Stealth.is_hidden_from(state, combatant, mover):
			return combatant
	return null


## Autres combattants vivants sur la case de `combatant`.
static func sharing_cell(state: CombatState, combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for other in state.combatants:
		if other != combatant and not other.dead and other.cell == combatant.cell:
			found.append(other)
	return found


## Fin de tour dans l'espace d'une autre créature (SRD « Moving Around Other
## Creatures ») : « you have the Prone condition unless you are Tiny or are
## of a larger size than the other creature ».
static func squeezed(state: CombatState, combatant: Combatant) -> Array[CombatEvent]:
	if combatant == null or combatant.dead or Effects.has_effect(state, combatant, Effect.PRONE):
		return []
	for other in sharing_cell(state, combatant):
		if combatant.definition.size <= other.definition.size and combatant.definition.size != CharacterDef.Size.TINY:
			return Effects.apply_effect(
				state, Effect.new(Effect.PRONE, combatant, combatant, Effect.Expiry.UNTIL_REMOVED)
			)
	return []


# Un trajet en cours : les cases parcourues par `mover` depuis le dernier
# événement, et celles des créatures qu'il traîne.
#
# Note GDScript : une classe interne (`class`) se déclare dans le fichier
# d'une autre ; elle n'a pas de nom global.
class _Trip:
	var mover: Combatant
	var unseen: bool
	var dragged: Array[Combatant] = []
	var _from: Vector2i
	var _walked: Array[Vector2i] = []
	var _dragged_from: Array[Vector2i] = []
	var _dragged_paths: Array[Array] = []

	func _init(p_mover: Combatant, p_unseen: bool, p_dragged: Array[Combatant]) -> void:
		mover = p_mover
		unseen = p_unseen
		dragged = p_dragged
		_from = p_mover.cell
		for target in dragged:
			_dragged_from.append(target.cell)
			_dragged_paths.append([])

	## Un pas de `mover` ; une créature traînée qui n'est plus à son contact
	## prend la case qu'il quitte.
	func step(cell: Vector2i) -> void:
		var left := mover.cell
		mover.cell = cell
		_walked.append(cell)
		for k in dragged.size():
			if GridPathfinder.chebyshev(dragged[k].cell, cell) > 1:
				dragged[k].cell = left
				_dragged_paths[k].append(left)

	## Événements des pas faits depuis le dernier appel.
	func flush() -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		if not _walked.is_empty():
			events.append(CombatantMovedEvent.new(mover, _from, _walked, unseen))
			_from = mover.cell
			_walked = []
		for k in dragged.size():
			if not _dragged_paths[k].is_empty():
				var path: Array[Vector2i] = []
				path.assign(_dragged_paths[k])
				events.append(CombatantMovedEvent.new(dragged[k], _dragged_from[k], path, false, true))
				_dragged_from[k] = dragged[k].cell
				_dragged_paths[k] = []
		return events
