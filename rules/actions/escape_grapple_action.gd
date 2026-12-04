## Se libérer d'une prise (SRD « Grappling » : « A Grappled creature can use
## its action to make a Strength (Athletics) or Dexterity (Acrobatics)
## check against the grapple's escape DC »). Le combattant prend la
## meilleure des deux compétences.
class_name EscapeGrappleAction
extends Action

const ID := &"escape_grapple"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "escape"


## Compétence la plus sûre pour se libérer : celle où un allié l'aide
## (action Aider, `state` donné), sinon Acrobaties si son bonus est plus
## grand, sinon Athlétisme.
static func skill(combatant: Combatant, state: CombatState = null) -> StringName:
	if state != null:
		for helped: StringName in [CharacterDef.ACROBATICS, CharacterDef.ATHLETICS]:
			if Effects.assist_for(state, combatant, helped) != null:
				return helped
	var definition := combatant.definition
	if definition.skill_bonus(CharacterDef.ACROBATICS) > definition.skill_bonus(CharacterDef.ATHLETICS):
		return CharacterDef.ACROBATICS
	return CharacterDef.ATHLETICS


## Chance de se libérer, de 0.0 à 1.0.
static func success_chance(combatant: Combatant, dc: int) -> float:
	var bonus := combatant.definition.skill_bonus(skill(combatant))
	var faces := 0
	for natural in range(1, 21):
		if natural + bonus >= dc:
			faces += 1
	return faces / 20.0


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _action_spent(state):
		return ACTION_ALREADY_USED
	if not Grappling.is_grappled(state, actor):
		return NOT_GRAPPLED
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var grapple := Effects.effect_on(state, actor, Effect.GRAPPLED)
	var grappler := grapple.source
	var dc := grapple.value
	var used := skill(actor, state)
	var bonus := actor.definition.skill_bonus(used)
	var label := D20Test.ACROBATICS if used == CharacterDef.ACROBATICS else D20Test.ATHLETICS
	var test := D20Test.new(actor, D20Test.Kind.ABILITY_CHECK, label, Dice.RollMode.NORMAL, bonus, dc)
	test.finish = func(roll: D20Roll, _next_dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= dc
		var event := EscapeAttemptedEvent.new(actor, grappler, used, roll, bonus, dc, success)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		if success:
			events.append_array(Grappling.end_grapple(state, actor, grappler, GrappleEndedEvent.ESCAPED))
		return events
	return state.roll_test(test, dice)


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_entry: Dictionary, actor: Combatant, _state: CombatState) -> Action:
	return EscapeGrappleAction.new(actor)
