## Un combattant a pris l'action Influencer : test de Charisme
## (Intimidation ou Persuasion), avec le désavantage. Réussi, `target` quitte
## le combat : il s'enfuit (Intimidation) ou se rend (Persuasion).
class_name InfluenceAttemptedEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
var skill: StringName
var roll: D20Roll
var bonus: int
var dc: int
var success: bool
## Un 1 a été relancé grâce à la Chance du Halfelin (`roll` est le nouveau jet).
var lucky: bool = false


func _init(
	p_combatant: Combatant,
	p_target: Combatant,
	p_skill: StringName,
	p_roll: D20Roll,
	p_bonus: int,
	p_dc: int,
	p_success: bool
) -> void:
	combatant = p_combatant
	target = p_target
	skill = p_skill
	roll = p_roll
	bonus = p_bonus
	dc = p_dc
	success = p_success


func total() -> int:
	return roll.natural + bonus
