## Garde le 1 sans utiliser la Chance du Halfelin. Le test reprend.
class_name DeclineLuckAction
extends Action


func answers() -> Script:
	return LuckWindow


func usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as LuckWindow).test
	state.pending = null
	test.luck_used = true
	return state.continue_test(test, dice)
