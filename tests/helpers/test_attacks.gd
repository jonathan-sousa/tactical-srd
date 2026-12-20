## Attaques résolues hors d'un combat, pour tester le calcul d'un jet et son
## affichage. Assemble les fonctions de AttackResolver qu'utilise le jeu
## (AttackSequence), sans capacité, décision ni dégâts appliqués.
extends RefCounted


## Jet d'attaque seul : d20, total, touché ou raté. Pas de dégâts.
static func roll(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	dice: Dice,
	mode: Dice.RollMode = Dice.RollMode.NORMAL,
	automatic_critical: bool = false,
	cover_bonus: int = 0,
) -> AttackResult:
	var prepared := AttackResolver.prepare_attack(
		attacker, target, weapon, target.armor_class(), automatic_critical, cover_bonus
	)
	return AttackResolver.with_roll(prepared, dice.roll_d20(mode))


## Dégâts de l'arme d'une attaque qui touche (`die_floor` : Great Weapon
## Fighting).
static func roll_damage(result: AttackResult, dice: Dice, die_floor: int = 1) -> void:
	AttackResolver.set_weapon_damage(result, AttackResolver.roll_weapon_damage(result, dice, die_floor))


## Jet d'attaque, puis dégâts de l'arme s'il touche.
static func resolve(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	dice: Dice,
	mode: Dice.RollMode = Dice.RollMode.NORMAL,
) -> AttackResult:
	var result := roll(attacker, target, weapon, dice, mode)
	if result.hit:
		roll_damage(result, dice)
	return result
