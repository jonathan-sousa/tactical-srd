## Garde le dé sans dépenser l'Inspiration héroïque. Le test ou l'attaque
## reprend avec ce dé.
class_name DeclineInspirationAction
extends Action


func answers() -> Script:
	return InspirationWindow


# Le jet contre la mort se relance à 0 PV, inconscient.
func usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as InspirationWindow
	state.pending = null
	if window.test == null:
		return window.resume_damage.call(dice)
	window.test.inspiration_used = true
	return state.continue_test(window.test, dice)
