## Un combattant agrippé a tenté de se libérer : test de Force (Athlétisme)
## ou de Dextérité (Acrobaties) contre le DD de la prise.
class_name EscapeAttemptedEvent
extends CombatEvent

var combatant: Combatant
var grappler: Combatant
## Compétence utilisée (CharacterDef.ATHLETICS ou ACROBATICS).
var skill: StringName
var roll: D20Roll
var bonus: int
var dc: int
var success: bool
## Un 1 a été relancé grâce à la Chance du Halfelin.
var lucky: bool = false


func _init(
	p_combatant: Combatant,
	p_grappler: Combatant,
	p_skill: StringName,
	p_roll: D20Roll,
	p_bonus: int,
	p_dc: int,
	p_success: bool
) -> void:
	combatant = p_combatant
	grappler = p_grappler
	skill = p_skill
	roll = p_roll
	bonus = p_bonus
	dc = p_dc
	success = p_success


func total() -> int:
	return roll.natural + bonus
