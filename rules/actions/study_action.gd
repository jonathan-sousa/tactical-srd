## Action Étudier (SRD « Study ») : « you make an Intelligence check to
## study your memory […] and call to mind an important piece of information
## about it ». La compétence vient de la table « Areas of Knowledge » : les
## Arcanes pour les Fées (les gobelins), l'Histoire pour les Humanoïdes, etc.
##
## Décisions de MJ (docs/rules-deviations.md) : on étudie un ennemi que l'on
## voit ; DD 10, une créature commune ; la réussite fait connaître ce type de
## monstre (sa fiche : PV exacts, attaques, capacités) pour toute la partie.
class_name StudyAction
extends Action

const ID := &"study"
## DD du test : « Easy » dans la table « Typical Difficulty Classes ».
const DC := 10

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "study"

## Ennemi étudié.
var target: Combatant


func _init(p_actor: Combatant, p_target: Combatant) -> void:
	super(p_actor)
	target = p_target


## Compétence qui renseigne sur ce type de créature (table « Areas of
## Knowledge »), vide si aucune.
static func skill_for(definition: CharacterDef) -> StringName:
	return CharacterDef.KNOWLEDGE_SKILLS.get(definition.creature_type, &"")


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if target == null or target.dead:
		return NO_TARGET
	if target.side == actor.side:
		return TARGET_NOT_ENEMY
	if not Targeting.can_see(state, actor, target):
		return TARGET_NOT_VISIBLE
	if Knowledge.knows(state, target.definition):
		return ALREADY_KNOWN
	if skill_for(target.definition).is_empty():
		return NO_TARGET
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var skill := skill_for(target.definition)
	var bonus := actor.definition.skill_bonus(skill)
	var test := D20Test.new(actor, D20Test.Kind.ABILITY_CHECK, skill, Dice.RollMode.NORMAL, bonus, DC)
	test.finish = func(rolled: D20Test, _dice: Dice) -> Array[CombatEvent]:
		var success := rolled.is_success()
		var event := StudyAttemptedEvent.new(actor, target, skill, rolled.roll, bonus, DC, success)
		event.lucky = rolled.is_lucky()
		if success and not state.known_monsters.has(target.definition.id):
			state.known_monsters.append(target.definition.id)
		return [event]
	return D20Tests.roll(state, test, dice)


func to_dict() -> Dictionary:
	return {"type": RECORD, "cell": RecordFields.cell_to_array(target.cell)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var studied := RecordFields.combatant_at(state, entry.get("cell"))
	return StudyAction.new(actor, studied) if studied != null else null
