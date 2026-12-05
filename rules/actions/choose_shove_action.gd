## Pousser : l'attaquant repousse la cible de 5 ft (`push`) ou la met à
## terre. Puis le déplacement suspendu reprend, s'il y en avait un.
class_name ChooseShoveAction
extends Action

const ID := &"choose_shove"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "shove_choice"

var push: bool


func _init(p_actor: Combatant, p_push: bool) -> void:
	super(p_actor)
	push = p_push


func answers() -> Script:
	return ShoveWindow


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ShoveWindow
	state.pending = null
	var events: Array[CombatEvent] = []
	if push:
		events.append_array(Grappling.push(state, window.target, window.push_cell))
	else:
		events.append_array(Grappling.knock_prone(state, window.target))
	events.append_array(Movement.resume_movement(state, window.reaction))
	return events


func to_record() -> Dictionary:
	return {"type": RECORD, "push": push}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	return ChooseShoveAction.new(actor, entry["push"]) if typeof(entry.get("push")) == TYPE_BOOL else null
