## Esprit tactique : lance 1d10 et l'ajoute au test raté ; s'il réussit
## alors, une utilisation de Second souffle est dépensée. Le test reprend
## ensuite.
class_name UseTacticalMindAction
extends Action

const ID := &"use_tactical_mind"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "use_tactical_mind"


func answers() -> Script:
	return TacticalMindWindow


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var test := (state.pending as TacticalMindWindow).test
	state.pending = null
	test.add_tactical_mind(dice)
	var spent := test.is_success()
	if spent:
		actor.spend_use(Feature.SECOND_WIND)
	var events: Array[CombatEvent] = [TacticalMindUsedEvent.new(actor, test.tactical_mind_roll, spent)]
	events.append_array(D20Tests.resume(state, test, dice))
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return UseTacticalMindAction.new(actor)
