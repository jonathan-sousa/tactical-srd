## Garde le 1 sans utiliser la Chance du Halfelin. Le test reprend.
class_name DeclineLuckAction
extends Action

const ID := &"decline_luck"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_luck"


func answers() -> Script:
	return LuckWindow


func is_usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as LuckWindow).test
	state.pending = null
	test.luck_used = true
	return state.continue_test(test, dice)


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineLuckAction.new(actor)
