## Chance du Halfelin : relance chaque d20 du test qui montre un 1, et le
## nouveau jet s'impose. Le test reprend ensuite.
class_name UseLuckAction
extends Action


func answers() -> Script:
	return LuckWindow


# Un jet contre la mort se fait à 0 PV, inconscient.
func usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as LuckWindow).test
	state.pending = null
	test.luck_used = true
	test.reroll_ones(dice)
	return state.continue_test(test, dice)
