## Interagir avec un objet (SRD « Interacting with Things ») : sortir un
## objet rangé, ranger un objet tenu, ou ramasser un objet au sol, dans sa
## case ou une case voisine. La première interaction du tour est gratuite ;
## la deuxième demande l'action Utiliser (« If you want to interact with a
## second object, you need to take the Utilize action »).
class_name InteractAction
extends Action

const ID := &"interact"
## Ramasser : l'action Interagir, réduite aux objets à portée de main (un
## bouton à part dans la barre de commandes).
const PICK_UP_ID := &"pick_up"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "interact"
## Noms des gestes dans un enregistrement de combat.
const HAND_STEP_NAMES: Dictionary[String, HandStep.Kind] = {
	"draw": HandStep.Kind.DRAW,
	"stow": HandStep.Kind.STOW,
	"pick_up": HandStep.Kind.PICK_UP,
}

var step: HandStep


func _init(p_actor: Combatant, p_step: HandStep) -> void:
	super(p_actor)
	step = p_step


static func draw(p_actor: Combatant, item: ItemDef) -> InteractAction:
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.DRAW, item))


static func stow(p_actor: Combatant, item: ItemDef) -> InteractAction:
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.STOW, item))


## Ramasser l'objet de cet identifiant posé sur `cell`, le sien ou un autre.
static func pick_up(p_actor: Combatant, item_id: StringName, cell: Vector2i) -> InteractAction:
	var item := p_actor.item_by_id(item_id)
	if item == null:
		item = DataRegistry.default().item(item_id)
	return InteractAction.new(p_actor, HandStep.new(HandStep.Kind.PICK_UP, item, cell))


## Ce geste prendrait-il l'action Utiliser (interaction gratuite déjà faite) ?
static func needs_utilize(state: CombatState) -> bool:
	return state.object_interaction_used


func _cost(state: CombatState) -> Cost:
	return Cost.ACTION if needs_utilize(state) else Cost.FREE


func _validate(state: CombatState) -> StringName:
	if not readied and state.object_interaction_used and state.action_used:
		return ACTION_ALREADY_USED
	if step.item == null:
		return NOTHING_TO_HANDLE
	match step.kind:
		HandStep.Kind.DRAW:
			if Inventory.stowed(actor, step.item) <= 0:
				return NO_WEAPON
			if Grappling.free_hands(state, actor) <= 0:
				return NO_FREE_HAND
		HandStep.Kind.STOW:
			if not actor.held.has(step.item):
				return NOT_HELD
		HandStep.Kind.PICK_UP:
			if GroundItems.item_at(state, step.cell, step.item.id) == null:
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


func to_record() -> Dictionary:
	return {
		"type": RECORD,
		"kind": HAND_STEP_NAMES.find_key(step.kind),
		"weapon": str(step.item.id),
		"cell": RecordFields.cell_to_array(step.cell),
	}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var step_kind: Variant = entry.get("kind")
	var hand_item := RecordFields.item(actor, entry.get("weapon"), entry.get("kind") == "pick_up")
	var item_cell: Variant = RecordFields.array_to_cell(entry.get("cell"))
	if typeof(step_kind) != TYPE_STRING or not HAND_STEP_NAMES.has(step_kind) or hand_item == null or item_cell == null:
		return null
	return InteractAction.new(actor, HandStep.new(HAND_STEP_NAMES[step_kind], hand_item, item_cell))
