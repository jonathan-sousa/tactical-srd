## Attaque sournoise du Roublard (SRD « Sneak Attack ») : une fois par tour,
## des dés de dégâts en plus avec une arme Finesse ou à distance, si
## l'attaque a l'avantage, ou si un allié non neutralisé est à 5 ft de la
## cible et que l'attaque n'a pas le désavantage.
class_name SneakAttackFeature
extends Feature

## Dés ajoutés aux dégâts (« 1d6 » au niveau 1).
@export var dice: String = "1d6"


func extra_damage_dice(
	state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef, mode: Dice.RollMode
) -> DiceExpression:
	if not weapon.has_property(WeaponDef.FINESSE) and weapon.kind != WeaponDef.Kind.RANGED:
		return null
	if mode == Dice.RollMode.DISADVANTAGE:
		return null
	if mode == Dice.RollMode.ADVANTAGE or _has_ally_next_to(state, attacker, target):
		return DiceExpression.parse(dice)
	return null


func _has_ally_next_to(state: CombatState, attacker: Combatant, target: Combatant) -> bool:
	for ally in state.combatants:
		if (
			ally != attacker
			and ally.side == attacker.side
			and not ally.is_down()
			and GridPathfinder.chebyshev(ally.cell, target.cell) <= 1
		):
			return true
	return false
