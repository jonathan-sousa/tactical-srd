## Garde le test raté sans l'Esprit tactique. Le test reprend.
class_name DeclineTacticalMindAction
extends Action

const ID := &"decline_tactical_mind"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_tactical_mind"


func answers() -> Script:
	return TacticalMindWindow


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as TacticalMindWindow).test
	state.pending = null
	test.tactical_mind_used = true
	return D20Tests.resume(state, test, dice)


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineTacticalMindAction.new(actor)
