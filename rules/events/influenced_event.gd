## Un combattant a pris l'action Influencer : test de Charisme
## (Intimidation ou Persuasion), avec le désavantage. Réussi, `target` quitte
## le combat : il s'enfuit (Intimidation) ou se rend (Persuasion).
class_name InfluencedEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
var skill: StringName
var d20: int
var bonus: int
var total: int
var dc: int
var success: bool
## Un 1 a été relancé grâce à la Chance du Halfelin (`d20` est le nouveau jet).
var lucky: bool = false


func _init(
	p_combatant: Combatant,
	p_target: Combatant,
	p_skill: StringName,
	p_d20: int,
	p_bonus: int,
	p_dc: int,
	p_success: bool
) -> void:
	combatant = p_combatant
	target = p_target
	skill = p_skill
	d20 = p_d20
	bonus = p_bonus
	total = p_d20 + p_bonus
	dc = p_dc
	success = p_success
