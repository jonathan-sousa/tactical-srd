## Fin du tour : la main passe au combattant suivant dans l'initiative.
class_name EndTurnAction
extends Action

const ID := &"end_turn"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "end_turn"


func is_usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	return state.advance_turn(dice)


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return EndTurnAction.new(actor)
