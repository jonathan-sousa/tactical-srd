## Le déclencheur est ignoré (« or ignore the trigger ») : l'action
## préparée reste prête, la réaction aussi, et le tour en cours reprend.
class_name DeclineReadiedAction
extends Action


func answers() -> Script:
	return ReadyWindow


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReadyWindow
	state.pending = null
	if window.move != null:
		state.suspended_moves.append(window.move)
	return [ReactionDeclinedEvent.new(actor, window.trigger)]
