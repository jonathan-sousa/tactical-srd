## Égalité d'initiative entre personnages : le joueur désigne celui qui
## joue en premier parmi eux (`first`). Les autres gardent leur ordre. La
## suite du début de combat reprend (Alert, premier tour).
class_name OrderInitiativeAction
extends Action

var first: Combatant


func _init(p_actor: Combatant, p_first: Combatant) -> void:
	super(p_actor)
	first = p_first


func answers() -> Script:
	return InitiativeTieWindow


# C'est le joueur qui ordonne ses personnages, pas une action de l'un d'eux.
func usable_while_incapacitated() -> bool:
	return true


func _validate(state: CombatState) -> StringName:
	var window := state.pending as InitiativeTieWindow
	return &"" if window != null and window.tied.has(first) else NO_TARGET


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as InitiativeTieWindow
	state.pending = null
	state.put_first_among(first, window.tied)
	return state.after_initiative_ties()
