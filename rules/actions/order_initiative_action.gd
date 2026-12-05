## Égalité d'initiative entre personnages : le joueur désigne celui qui
## joue en premier parmi eux (`first`). Les autres gardent leur ordre. La
## suite du début de combat reprend (Alert, premier tour).
class_name OrderInitiativeAction
extends Action

const ID := &"order_initiative"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "order_initiative"

var first: Combatant


func _init(p_actor: Combatant, p_first: Combatant) -> void:
	super(p_actor)
	first = p_first


func answers() -> Script:
	return InitiativeTieWindow


# C'est le joueur qui ordonne ses personnages, pas une action de l'un d'eux.
func is_usable_while_incapacitated() -> bool:
	return true


func _validate(state: CombatState) -> StringName:
	var window := state.pending as InitiativeTieWindow
	return &"" if window != null and window.tied.has(first) else NO_TARGET


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as InitiativeTieWindow
	state.pending = null
	state.put_first_among(first, window.tied)
	return state.after_initiative_ties()


func to_record() -> Dictionary:
	return {"type": RECORD, "first": RecordFields.cell_to_array(first.position)}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(entry: Dictionary, actor: Combatant, state: CombatState) -> Action:
	var first_one := RecordFields.combatant_at(state, entry.get("first"))
	return OrderInitiativeAction.new(actor, first_one) if first_one != null else null
