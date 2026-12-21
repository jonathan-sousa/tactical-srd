## Dégâts en plus à chaque touche d'une arme donnée (la Lame du pacte du
## Cultist Fanatic : « Hit: 6 (1d8 + 2) Slashing damage plus 7 (2d6)
## Necrotic damage »). Le moteur n'applique qu'un type de dégâts par
## touche : ces dés comptent dans le type de l'arme (docs/rules-deviations.md),
## ce qui ne change rien tant qu'aucune cible ne résiste à l'un sans l'autre.
class_name WeaponRiderFeature
extends Feature

## L'arme dont chaque touche porte ces dés.
@export var weapon: WeaponDef
## Dés ajoutés aux dégâts, doublés au critique.
@export var dice: String = "2d6"


func extra_damage_dice(
	_state: CombatState, _attacker: Combatant, _target: Combatant, p_weapon: WeaponDef, _mode: Dice.RollMode
) -> DiceExpression:
	return DiceExpression.parse(dice) if weapon != null and p_weapon.id == weapon.id else null
