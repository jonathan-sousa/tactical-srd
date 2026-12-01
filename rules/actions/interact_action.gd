## Interagir avec un objet (SRD « Interacting with Things ») : sortir une
## arme rangée, ranger une arme tenue, ou ramasser une arme au sol, dans sa
## case ou une case voisine. La première interaction du tour est gratuite ;
## la deuxième demande l'action Utiliser (« If you want to interact with a
## second object, you need to take the Utilize action »).
class_name InteractAction
extends Action

const ID := &"interact"

var step: HandStep


func _init(p_actor: Combatant, p_step: HandStep) -> void:
	super(p_actor)
	step = p_step


static func draw(p_actor: Combatant, weapon: WeaponDef) -> InteractAction:
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.DRAW, weapon))


static func stow(p_actor: Combatant, weapon: WeaponDef) -> InteractAction:
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.STOW, weapon))


## Ramasser l'arme de cet identifiant posée sur `cell`, la sienne ou une autre.
static func pick_up(p_actor: Combatant, weapon_id: StringName, cell: Vector2i) -> InteractAction:
	var weapon := p_actor.weapon_by_id(weapon_id)
	if weapon == null:
		weapon = WeaponDef.find(weapon_id)
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.PICK_UP, weapon, cell))


## Ce geste prendrait-il l'action Utiliser (interaction gratuite déjà faite) ?
static func needs_utilize(state: CombatState) -> bool:
	return state.object_interaction_used


func _validate(state: CombatState) -> StringName:
	if not readied and state.object_interaction_used and state.action_used:
		return ACTION_ALREADY_USED
	if step.weapon == null:
		return NOTHING_TO_HANDLE
	match step.kind:
		HandStep.Kind.DRAW:
			if Inventory.stowed(actor, step.weapon) <= 0:
				return NO_WEAPON
			if Grappling.free_hands(state, actor) <= 0:
				return NO_FREE_HAND
		HandStep.Kind.STOW:
			if not actor.held.has(step.weapon):
				return NOT_HELD
		HandStep.Kind.PICK_UP:
			if GroundItems.item_at(state, step.cell, step.weapon.id) == null:
				return NOTHING_TO_PICK_UP
			if GridPathfinder.chebyshev(step.cell, actor.position) > 1:
				return ITEM_OUT_OF_REACH
			if Grappling.free_hands(state, actor) <= 0:
				return NO_FREE_HAND
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	# Préparée, c'est l'action Utiliser, payée au tour où on l'a préparée.
	var utilize := readied or state.object_interaction_used
	if readied:
		pass
	elif utilize:
		state.action_used = true
	else:
		state.object_interaction_used = true
	Hands.perform(state, actor, step)
	return [HandsChangedEvent.new(actor, step, utilize)]
