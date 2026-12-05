## Réaction refusée : le combattant laisse passer, garde sa réaction, et le
## déplacement suspendu reprend.
class_name DeclineReactionAction
extends Action

const ID := &"decline_reaction"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_reaction"


func answers() -> Script:
	return ReactionWindow


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReactionWindow
	state.pending = null
	var events: Array[CombatEvent] = [ReactionDeclinedEvent.new(actor, window.mover)]
	events.append_array(Movement.resume_movement(state, window))
	return events


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineReactionAction.new(actor)
