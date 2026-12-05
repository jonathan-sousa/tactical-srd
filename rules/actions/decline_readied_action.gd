## Le déclencheur est ignoré (« or ignore the trigger ») : l'action
## préparée reste prête, la réaction aussi, et le tour en cours reprend.
class_name DeclineReadiedAction
extends Action

const ID := &"decline_readied"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_readied"


func answers() -> Script:
	return ReadyWindow


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReadyWindow
	state.pending = null
	if window.move != null:
		state.suspended_moves.append(window.move)
	return [ReactionDeclinedEvent.new(actor, window.trigger)]


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineReadiedAction.new(actor)
