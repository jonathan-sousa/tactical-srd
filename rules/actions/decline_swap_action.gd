## Alert : garder son initiative. Le combat commence.
class_name DeclineSwapAction
extends Action

const ID := &"decline_swap"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_swap"


func answers() -> Script:
	return InitiativeSwapWindow


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	state.pending = null
	return state.begin_first_turn()


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineSwapAction.new(actor)
