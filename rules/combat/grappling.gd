## Agripper et pousser (SRD « Grappled », « Unarmed Strike ») : qui agrippe
## qui, les mains que cela prend, la fin d'une prise, et le déplacement
## forcé de Pousser. Règles pures sur l'état du combat.
class_name Grappling
extends RefCounted


## Agrippé (condition Grappled) ?
static func is_grappled(state: CombatState, combatant: Combatant) -> bool:
	return Effects.has_effect(state, combatant, Effect.GRAPPLED)


## Ceux qui agrippent `combatant`.
static func grapplers_of(state: CombatState, combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for effect in state.effects:
		if effect.target == combatant and effect.id == Effect.GRAPPLED:
			found.append(effect.source)
	return found


## Ceux que `combatant` agrippe : une main prise pour chacun (« One Grapple
## per Hand »).
static func grappled_by(state: CombatState, combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for effect in state.effects:
		if effect.source == combatant and effect.id == Effect.GRAPPLED:
			found.append(effect.target)
	return found


## Mains libres : ni arme tenue, ni créature agrippée.
static func free_hands(state: CombatState, combatant: Combatant) -> int:
	return combatant.hands_without_weapon() - grappled_by(state, combatant).size()


## Fin de la prise de `grappler` sur `target`. Rien s'il ne l'agrippait pas.
static func end_grapple(
	state: CombatState, target: Combatant, grappler: Combatant, reason: StringName
) -> Array[CombatEvent]:
	if not Effects.remove_effect_from(state, target, Effect.GRAPPLED, grappler):
		return []
	return [GrappleEndedEvent.new(target, grappler, reason)]


## Toutes les prises de `grappler` prennent fin.
static func release_grapples_of(state: CombatState, grappler: Combatant, reason: StringName) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for target in grappled_by(state, grappler):
		events.append_array(end_grapple(state, target, grappler, reason))
	return events


## Une prise prend fin quand la cible n'est plus à portée de son agrippeur
## (« if the distance between the Grappled target and the grappler exceeds
## the grapple's range » : 5 ft, une case).
static func end_distant_grapples(state: CombatState) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for effect: Effect in state.effects.duplicate():
		if (
			effect.id == Effect.GRAPPLED
			and GridPathfinder.chebyshev(effect.source.position, effect.target.position) > 1
		):
			events.append_array(end_grapple(state, effect.target, effect.source, GrappleEndedEvent.DISTANCE))
	return events


## Case où Pousser repousse `target` (« push it 5 feet away ») : une case
## voisine de la sienne, plus loin de `pusher`, libre de décor et de
## créature. Décision de MJ : tout droit si possible, sinon la plus proche
## de cette direction (puis la plus haute, la plus à gauche). NO_CELL s'il
## n'y en a pas.
static func push_cell(state: CombatState, pusher: Combatant, target: Combatant) -> Vector2i:
	var direction := Vector2i(
		signi(target.position.x - pusher.position.x), signi(target.position.y - pusher.position.y)
	)
	var straight := target.position + direction
	var distance := GridPathfinder.chebyshev(pusher.position, target.position)
	var best := CombatState.NO_CELL
	var best_score: Array[int] = []
	for offset in GridPathfinder.NEIGHBOUR_OFFSETS:
		var cell := target.position + offset
		if GridPathfinder.chebyshev(pusher.position, cell) <= distance:
			continue
		if (
			not state.pathfinder.is_inside(cell)
			or state.pathfinder.is_blocked(cell)
			or state.combatant_at(cell) != null
		):
			continue
		var score: Array[int] = [(cell - straight).length_squared(), cell.y, cell.x]
		if best == CombatState.NO_CELL or score < best_score:
			best = cell
			best_score = score
	return best


## Repousse `target` sur `cell` : un déplacement forcé, qui ne provoque pas
## d'attaque d'opportunité. Une prise désormais hors de portée prend fin.
static func push(state: CombatState, target: Combatant, cell: Vector2i) -> Array[CombatEvent]:
	var from := target.position
	target.position = cell
	var path: Array[Vector2i] = [cell]
	var moved := CombatantMovedEvent.new(target, from, path, false, true)
	moved.pushed = true
	var events: Array[CombatEvent] = [moved]
	events.append_array(end_distant_grapples(state))
	return events


## Met `target` à terre (Pousser), s'il ne l'est pas déjà.
static func knock_prone(state: CombatState, target: Combatant) -> Array[CombatEvent]:
	if Effects.has_effect(state, target, Effect.PRONE):
		return []
	return Effects.apply_effect(state, Effect.new(Effect.PRONE, target, target, Effect.Expiry.UNTIL_REMOVED))
