## Action Aider (SRD « Help ») :
## - un ennemi qu'on voit : on le distrait (« Assist an Attack Roll »). La
##   prochaine attaque d'un de nos alliés contre lui a l'avantage, jusqu'au
##   début de notre prochain tour ;
## - un allié mourant : on tente de le stabiliser (« Stabilizing a
##   Character »), test de Sagesse (Médecine) DD 10. Le SRD ne dit pas à
##   quelle distance : premiers soins, donc au contact (décision de MJ) ;
## - un allié debout, avec une compétence qu'on maîtrise (« Assist an
##   Ability Check ») : son prochain test avec elle a l'avantage, jusqu'au
##   début de notre prochain tour. « Near enough to assist verbally or
##   physically » : décision de MJ, on se voit (ligne de vue dégagée).
## Distraire et stabiliser se font au contact (5 ft).
class_name HelpAction
extends Action

const ID := &"help"
## DD du test de Médecine pour stabiliser.
const STABILIZE_DC := 10

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "help"

## Ennemi à distraire, allié à stabiliser ou à aider.
var target: Combatant
## Compétence de l'aide à un test, vide pour distraire ou stabiliser.
var skill: StringName = &""


func _init(p_actor: Combatant, p_target: Combatant) -> void:
	super(p_actor)
	target = p_target


## Aider `ally` à son prochain test de `p_skill`.
static func assist(p_actor: Combatant, ally: Combatant, p_skill: StringName) -> HelpAction:
	var help := HelpAction.new(p_actor, ally)
	help.skill = p_skill
	return help


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if not skill.is_empty():
		return _validate_assist(state)
	if target == null or target == actor or target.dead:
		return NO_TARGET
	if GridPathfinder.chebyshev(actor.cell, target.cell) > 1:
		return TARGET_OUT_OF_REACH
	if target.side == actor.side:
		return &"" if target.is_dying() else NOT_DYING
	if Stealth.is_hidden_from(state, target, actor):
		return NO_TARGET
	return &""


func _validate_assist(state: CombatState) -> StringName:
	if target == null or target == actor or target.side != actor.side or target.is_down():
		return NO_TARGET
	if not CharacterDef.SKILL_ABILITIES.has(skill) or not actor.definition.is_skill_proficient(skill):
		return NOT_PROFICIENT
	if not state.line_of_sight.is_clear(actor.cell, target.cell):
		return TARGET_NOT_VISIBLE
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	if not skill.is_empty():
		var effect := Effect.new(Effect.ASSISTED, target, actor, Effect.Expiry.START_OF_SOURCE_TURN)
		effect.skill = skill
		Effects.add_effect(state, effect)
		return [ActionTakenEvent.new(actor, ID), AssistGivenEvent.new(actor, target, skill)]
	if target.side == actor.side:
		return _stabilize(state, dice)
	Effects.add_effect(state, Effect.new(Effect.HELPED, target, actor, Effect.Expiry.START_OF_SOURCE_TURN))
	return [ActionTakenEvent.new(actor, ID), EffectAppliedEvent.new(target, Effect.HELPED)]


## Chance que `helper` stabilise un allié (Médecine DD 10), de 0.0 à 1.0,
## avec l'avantage si un allié l'aide pour ce test (CombatState.roll_test).
static func stabilize_chance(state: CombatState, helper: Combatant) -> float:
	var bonus := helper.definition.skill_bonus(CharacterDef.MEDICINE)
	var assisted := Effects.assist_for(state, helper, CharacterDef.MEDICINE) != null
	return D20Test.success_chance(bonus, STABILIZE_DC, Dice.RollMode.ADVANTAGE if assisted else Dice.RollMode.NORMAL)


func _stabilize(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var bonus := actor.definition.skill_bonus(CharacterDef.MEDICINE)
	var test := D20Test.new(
		actor, D20Test.Kind.ABILITY_CHECK, CharacterDef.MEDICINE, Dice.RollMode.NORMAL, bonus, STABILIZE_DC
	)
	test.finish = func(roll: D20Roll, _dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= STABILIZE_DC
		var event := StabilizeAttemptedEvent.new(actor, target, roll, bonus, success)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		if success:
			target.stable = true
			target.reset_death_saves()
			events.append_array(state.check_end())
		return events
	return state.roll_test(test, dice)


func to_dict() -> Dictionary:
	var entry := {"type": RECORD, "cell": RecordFields.cell_to_array(target.cell)}
	if not skill.is_empty():
		entry["skill"] = str(skill)
	return entry


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var helped := RecordFields.combatant_at(state, entry.get("cell"))
	if helped == null:
		return null
	if not entry.has("skill"):
		return HelpAction.new(actor, helped)
	var help_skill: Variant = entry["skill"]
	if typeof(help_skill) != TYPE_STRING or not CharacterDef.SKILL_ABILITIES.has(StringName(help_skill)):
		return null
	return HelpAction.assist(actor, helped, StringName(help_skill))
