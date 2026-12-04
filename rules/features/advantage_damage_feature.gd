## Dégâts en plus quand le jet d'attaque a l'avantage (« plus 1d4 dégâts si
## le jet d'attaque avait l'avantage » du bloc du Gobelin guerrier).
class_name AdvantageDamageFeature
extends Feature

## Dés ajoutés aux dégâts.
@export var dice: String = "1d4"


func extra_damage_dice(
	_state: CombatState, _attacker: Combatant, _target: Combatant, _weapon: WeaponDef, mode: Dice.RollMode
) -> DiceExpression:
	return DiceExpression.parse(dice) if mode == Dice.RollMode.ADVANTAGE else null
