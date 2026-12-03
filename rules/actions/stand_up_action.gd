## Se relever (condition Prone) : coûte la moitié de sa vitesse en
## déplacement, arrondie à l'inférieur. Impossible avec une vitesse de 0.
class_name StandUpAction
extends Action

const ID := &"stand_up"
## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "stand_up"

## Déplacement nécessaire pour se relever, en cases.
@warning_ignore("integer_division")
static func cost(state: CombatState, combatant: Combatant) -> int:
	return Movement.speed_in_squares(state, combatant) / 2


func _validate(state: CombatState) -> StringName:
	if not Effects.has_effect(state, actor, Effect.PRONE):
		return NOT_PRONE
	var squares := cost(state, actor)
	if Movement.speed_in_squares(state, actor) == 0 or state.movement_left < squares:
		return NOT_ENOUGH_MOVEMENT
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	Movement.spend_movement(state, cost(state, actor))
	Effects.remove_effect(state, actor, Effect.PRONE)
	return [EffectEndedEvent.new(actor, Effect.PRONE)]


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_entry: Dictionary, actor: Combatant, _state: CombatState) -> Action:
	return StandUpAction.new(actor)
