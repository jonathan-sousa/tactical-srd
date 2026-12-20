## Une potion de soins a été bue (voir PotionAction) : `combatant` la boit,
## ou la fait boire à `target`.
class_name PotionDrunkEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
var potion: PotionDef
var roll: DiceRoll
## PV réellement rendus (le jet peut dépasser le maximum).
var amount: int
var hp_after: int
## Potions de cette sorte qu'il lui reste.
var left: int


func _init(
	p_combatant: Combatant, p_target: Combatant, p_potion: PotionDef, p_roll: DiceRoll, p_amount: int, p_left: int
) -> void:
	combatant = p_combatant
	target = p_target
	potion = p_potion
	roll = p_roll
	amount = p_amount
	hp_after = p_target.hp
	left = p_left


## La créature était à 0 PV : elle reprend connaissance.
func woke() -> bool:
	return amount > 0 and hp_after == amount
