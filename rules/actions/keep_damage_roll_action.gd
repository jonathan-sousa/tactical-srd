## Savage Attacker : garde l'un des deux jets de dégâts (`index` 0 ou 1).
## L'attaque reprend avec ce jet.
class_name KeepDamageRollAction
extends Action

const ID := &"keep_damage_roll"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "keep_damage_roll"

var index: int


func _init(p_actor: Combatant, p_index: int) -> void:
	super(p_actor)
	index = p_index


func answers() -> Script:
	return SavageAttackerWindow


func _validate(_state: CombatState) -> StringName:
	return &"" if index == 0 or index == 1 else NO_TARGET


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as SavageAttackerWindow
	state.pending = null
	window.result.discarded_damage_roll = window.rolls[1 - index]
	return window.resume.call(window.rolls[index], dice)


func to_record() -> Dictionary:
	return {"type": RECORD, "index": index}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var roll_index: Variant = entry.get("index")
	if not RecordFields.is_whole_number(roll_index) or (int(roll_index) != 0 and int(roll_index) != 1):
		return null
	return KeepDamageRollAction.new(actor, int(roll_index))
