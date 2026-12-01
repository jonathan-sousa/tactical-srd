## Déplacement vers une case, par le chemin le moins coûteux (le terrain
## difficile coûte double ; à terre, on rampe : voir GridPathfinder), dans la
## limite du déplacement restant. Peut être fractionné avant et après l'attaque.
## Quitter l'allonge d'un ennemi peut provoquer une attaque d'opportunité.
class_name MoveAction
extends Action

var destination: Vector2i
## Déplacement préparé avec Se désengager : il ne provoque pas d'attaque
## d'opportunité (décision de MJ, voir ReadyAction).
var disengage := false


func _init(p_actor: Combatant, p_destination: Vector2i) -> void:
	super(p_actor)
	destination = p_destination


## Déplacement préparé (« move up to your Speed »), joué par la réaction :
## jusqu'à sa vitesse, sans toucher au déplacement du tour en cours.
static func readied_move(p_actor: Combatant, p_destination: Vector2i, p_disengage: bool = false) -> MoveAction:
	var move := MoveAction.new(p_actor, p_destination)
	move.readied = true
	move.disengage = p_disengage
	return move


func _validate(state: CombatState) -> StringName:
	if destination == actor.position:
		return SAME_CELL
	var path := Movement.find_path(state, actor, destination)
	if path.is_empty():
		return CELL_UNREACHABLE
	var budget := state.speed_in_squares(actor) if readied else state.movement_left
	if Movement.path_cost(state, actor, path) > budget:
		return NOT_ENOUGH_MOVEMENT
	return &""


## Le déplacement se fait case par case : il peut s'arrêter en chemin sur
## une fenêtre de réaction (attaque d'opportunité), puis reprendre.
func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	if disengage:
		# « for the rest of the current turn » : le tour de celui qui joue.
		Effects.add_effect(
			state, Effect.new(Effect.DISENGAGED, actor, state.active(), Effect.Expiry.END_OF_SOURCE_TURN)
		)
	return Movement.walk(state, actor, Movement.find_path(state, actor, destination), [], not readied)
