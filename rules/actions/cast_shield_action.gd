## Réponse à ShieldWindow : lancer Bouclier. La CA monte de 5, contre
## l'attaque qui a touché aussi ; l'attaque reprend.
class_name CastShieldAction
extends Action

const ID := &"cast_shield"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "cast_shield"


func answers() -> Script:
	return ShieldWindow


func _cost(_state: CombatState) -> Cost:
	return Cost.REACTION


func _validate(state: CombatState) -> StringName:
	if not ShieldSpell.is_offered(state, actor):
		return INVALID_CHOICE
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ShieldWindow
	state.pending = null
	var events := ShieldSpell.cast(state, actor)
	var raised := AttackResolver.with_armor_bonus(window.result, ShieldSpell.ARMOR_CLASS_BONUS)
	events.append_array(window.resume.call(raised, dice))
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return CastShieldAction.new(actor)
