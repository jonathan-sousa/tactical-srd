## Garde le dé sans dépenser l'Inspiration héroïque. Le test ou l'attaque
## reprend avec ce dé.
class_name DeclineInspirationAction
extends Action

const ID := &"decline_inspiration"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_inspiration"


func answers() -> Script:
	return InspirationWindow


# Le jet contre la mort se relance à 0 PV, inconscient.
func is_usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as InspirationWindow
	state.pending = null
	if window.test == null:
		return window.resume_damage.call(dice)
	window.test.inspiration_used = true
	return state.continue_test(window.test, dice)


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_entry: Dictionary, actor: Combatant, _state: CombatState) -> Action:
	return DeclineInspirationAction.new(actor)
