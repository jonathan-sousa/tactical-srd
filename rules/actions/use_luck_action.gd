## Chance du Halfelin : relance chaque d20 du test qui montre un 1, et le
## nouveau jet s'impose. Le test reprend ensuite.
class_name UseLuckAction
extends Action

const ID := &"use_luck"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "use_luck"


func answers() -> Script:
	return LuckWindow


# Un jet contre la mort se fait à 0 PV, inconscient.
func is_usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as LuckWindow).test
	state.pending = null
	test.luck_used = true
	test.reroll_ones(dice)
	return state.continue_test(test, dice)


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return UseLuckAction.new(actor)
