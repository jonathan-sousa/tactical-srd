## Réponse à ShieldWindow : ne pas lancer Bouclier. L'attaque reprend et
## touche.
class_name DeclineShieldAction
extends Action

const ID := &"decline_shield"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "decline_shield"


func answers() -> Script:
	return ShieldWindow


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ShieldWindow
	state.pending = null
	return window.resume.call(window.result, dice)


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return DeclineShieldAction.new(actor)
