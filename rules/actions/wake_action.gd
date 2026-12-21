## Réveiller (Sommeil, SRD « Sleep ») : « The spell ends on a target if […]
## someone within 5 feet of it takes an action to shake it out of the
## spell's effect. » Une action, au contact d'une créature engourdie ou
## endormie par le sort, quel que soit son camp.
##
## Seule l'IA s'en sert : aucun personnage du groupe ne peut être endormi
## (docs/rules-deviations.md).
class_name WakeAction
extends Action

const ID := &"wake"
## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "wake"

## Créature à secouer.
var target: Combatant


func _init(p_actor: Combatant, p_target: Combatant) -> void:
	super(p_actor)
	target = p_target


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if target == null or target == actor or target.dead or not SleepSpell.is_under(state, target):
		return NO_TARGET
	if GridPathfinder.chebyshev(actor.cell, target.cell) > 1:
		return TARGET_OUT_OF_REACH
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var events: Array[CombatEvent] = [CombatantWokenEvent.new(target, actor)]
	events.append_array(SleepSpell.wake(state, target))
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD, "cell": RecordFields.cell_to_array(target.cell)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var sleeper := RecordFields.combatant_at(state, entry.get("cell"))
	if sleeper == null:
		return null
	return WakeAction.new(actor, sleeper)
