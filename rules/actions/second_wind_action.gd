## Second Wind (Guerrier niveau 1) : action bonus, regagne 1d10 + niveau de
## Guerrier en PV. Deux utilisations au niveau 1. Les dés et le nombre
## d'utilisations sont ceux de sa capacité (SecondWindFeature).
class_name SecondWindAction
extends Action

const ID := &"second_wind"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "second_wind"


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION


func _validate(state: CombatState) -> StringName:
	if not actor.definition.has_feature(Feature.SECOND_WIND):
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.SECOND_WIND) <= 0:
		return NO_USES_LEFT
	if state.bonus_action_used:
		return BONUS_ACTION_ALREADY_USED
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	state.bonus_action_used = true
	actor.spend_use(Feature.SECOND_WIND)
	var feature := actor.definition.feature(Feature.SECOND_WIND) as SecondWindFeature
	var expression := DiceExpression.parse(feature.healing_dice).with_modifier(actor.definition.level)
	var roll := dice.roll(expression)
	var healed := actor.heal(roll.total)
	return [CombatantHealedEvent.new(actor, healed, roll, actor.hp)]


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return SecondWindAction.new(actor)
