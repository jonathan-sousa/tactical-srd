## Action Influencer (SRD « Influence ») : « you urge a monster to do
## something ». Ici, pousser un ennemi à quitter le combat : fuir
## (Intimidation) ou se rendre (Persuasion).
##
## Le SRD laisse au MJ l'attitude du monstre. Décisions de MJ
## (docs/rules-deviations.md) :
## - il hésite (test) s'il est en sang (la moitié de ses PV ou moins) ou le
##   dernier de son camp debout ; sinon il refuse, sans test, et l'action
##   n'est pas prise ;
## - on influence un ennemi en vue (les gobelins parlent le commun) ;
## - test avec le désavantage : il est hostile (« Hostile [Attitude] ») ;
##   DD 15 ou son Intelligence, la plus haute (SRD) ;
## - raté, on ne réessaie pas de la même façon (même compétence) sur lui
##   pendant ce combat (le SRD dit 24 heures).
class_name InfluenceAction
extends Action

const ID := &"influence"
## Compétences proposées : Intimidation (fuir), Persuasion (se rendre).
const SKILLS: Array[StringName] = [CharacterDef.INTIMIDATION, CharacterDef.PERSUASION]
## DD minimal du SRD.
const BASE_DC := 15

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "influence"

var target: Combatant
var skill: StringName


func _init(p_actor: Combatant, p_target: Combatant, p_skill: StringName) -> void:
	super(p_actor)
	target = p_target
	skill = p_skill


## DD : 15 ou le score d'Intelligence du monstre, le plus haut.
static func dc_for(monster: Combatant) -> int:
	return maxi(BASE_DC, monster.definition.intelligence)


## Hésite-t-il (test possible) ? En sang, ou le dernier de son camp debout.
static func hesitates(state: CombatState, monster: Combatant) -> bool:
	if HealthStatus.of_combatant(monster) == HealthStatus.Status.BLOODIED:
		return true
	for other in state.combatants:
		if other != monster and other.side == monster.side and not other.is_down():
			return false
	return true


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if target == null or target.dead:
		return NO_TARGET
	if target.side == actor.side:
		return TARGET_NOT_ENEMY
	if target.is_down():
		return NO_TARGET
	if not SKILLS.has(skill):
		return INVALID_CHOICE
	if not Targeting.can_see(state, actor, target):
		return TARGET_NOT_VISIBLE
	if has_tried(state, target, skill):
		return ALREADY_TRIED
	if not hesitates(state, target):
		return UNWILLING
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var bonus := actor.definition.skill_bonus(skill)
	var dc := dc_for(target)
	# Hostile : désavantage. Charmé par celui qui l'influence : l'avantage du
	# charmeur l'annule (condition Charmé, « Social Advantage »).
	var advantage := 1 if Conditions.is_charmed_by(state, target, actor) else 0
	var mode := AdvantageResolver.combine(advantage, 1)
	var test := D20Test.new(actor, D20Test.Kind.ABILITY_CHECK, skill, mode, bonus, dc)
	test.finish = func(rolled: D20Test, next_dice: Dice) -> Array[CombatEvent]:
		var success := rolled.is_success()
		var event := InfluenceAttemptedEvent.new(actor, target, skill, rolled.roll, bonus, dc, success)
		event.lucky = rolled.is_lucky()
		var events: Array[CombatEvent] = [event]
		if success:
			# Influencer préparé contre la créature dont c'est le tour : son
			# tour s'arrête avec son départ.
			var during_its_turn := state.active() == target
			state.remove_combatant(target)
			events.append_array(state.check_end())
			if during_its_turn and not state.over:
				events.append_array(state.pass_turn(next_dice))
		else:
			_note_attempt(state, target, skill)
		return events
	return D20Tests.roll(state, test, dice)


func to_dict() -> Dictionary:
	return {"type": RECORD, "cell": RecordFields.cell_to_array(target.cell), "skill": str(skill)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var influenced := RecordFields.combatant_at(state, entry.get("cell"))
	var influence_skill: Variant = entry.get("skill")
	if influenced == null or typeof(influence_skill) != TYPE_STRING or not SKILLS.has(StringName(influence_skill)):
		return null
	return InfluenceAction.new(actor, influenced, StringName(influence_skill))


## Cette façon d'influencer `target` a-t-elle déjà échoué ?
static func has_tried(state: CombatState, target: Combatant, skill: StringName) -> bool:
	return state.influence_attempts.has(target) and (state.influence_attempts[target] as Array).has(skill)


## Note une tentative ratée : cette façon ne marchera plus sur `target`.
static func _note_attempt(state: CombatState, target: Combatant, skill: StringName) -> void:
	if not state.influence_attempts.has(target):
		state.influence_attempts[target] = []
	(state.influence_attempts[target] as Array).append(skill)
