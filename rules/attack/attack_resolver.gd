## Résolution d'un jet d'attaque et de ses dégâts (SRD 5.2.1).
##
## Fonctions pures : elles calculent un résultat sans toucher aux PV. Le
## déroulé complet d'une attaque (dégâts appliqués, maîtrises, relance) est
## dans AttackSequence.
class_name AttackResolver
extends RefCounted


## Attaque prête à recevoir son d20 (voir `with_roll`) : bonus d'attaque, CA
## de la cible (`armor_class`, voir ArmorClass), abri.
static func prepare_attack(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	armor_class: int,
	automatic_critical: bool = false,
	cover_bonus: int = 0,
) -> AttackResult:
	var result := AttackResult.new()
	result.attacker = attacker
	result.target = target
	result.weapon = weapon
	result.damage_type = weapon.damage_type
	result.automatic_critical = automatic_critical
	# Jet d'attaque : d20 + modificateur de caractéristique + maîtrise.
	result.bonus = attacker.attack_bonus(weapon)
	result.cover_bonus = cover_bonus
	result.target_armor_class = armor_class + cover_bonus
	return result


## L'attaque préparée avec son d20 : touché ou raté, critique. Une copie, pour
## relancer le d20 (Inspiration héroïque) sans toucher au premier résultat.
static func with_roll(previous: AttackResult, roll: D20Roll) -> AttackResult:
	var result := AttackResult.new()
	result.attacker = previous.attacker
	result.target = previous.target
	result.weapon = previous.weapon
	result.damage_type = previous.damage_type
	result.bonus = previous.bonus
	result.target_armor_class = previous.target_armor_class
	result.cover_bonus = previous.cover_bonus
	result.advantage = previous.advantage
	result.opportunity = previous.opportunity
	result.ranged = previous.ranged
	result.off_hand = previous.off_hand
	result.readied = previous.readied
	result.automatic_critical = previous.automatic_critical
	_apply_roll(result, roll)
	return result


## La même attaque contre une CA relevée de `bonus` (Bouclier, lancé par la
## cible touchée) : le même d20, touché ou raté de nouveau. Un 20 naturel
## touche toujours.
static func with_armor_bonus(previous: AttackResult, bonus: int) -> AttackResult:
	var raised := with_roll(previous, previous.roll)
	raised.target_armor_class += bonus
	_apply_roll(raised, previous.roll)
	return raised


## Lance les dés de l'arme d'une touche, modificateur compris (doublés au
## critique, aucun dé sous `die_floor`). Ne touche pas aux dégâts.
static func roll_weapon_damage(result: AttackResult, dice: Dice, die_floor: int) -> DiceRoll:
	result.damage_die_floor = die_floor
	return _roll_weapon_dice(_weapon_damage_expression(result), dice, die_floor)


## Le jet des dés de l'arme gardé fixe les dégâts de la touche.
static func set_weapon_damage(result: AttackResult, roll: DiceRoll) -> void:
	result.damage_roll = roll
	result.damage = maxi(roll.total, 0)


## Inspiration héroïque sur les dégâts : relance le plus bas des dés de
## l'arme (le plancher des dés, Great Weapon Fighting, s'applique au
## nouveau dé). Renvoie
## [ancien dé, nouveau dé].
static func reroll_lowest_damage_die(result: AttackResult, dice: Dice) -> Array[int]:
	var roll := result.damage_roll
	var lowest := 0
	for i in roll.rolls.size():
		if roll.rolls[i] < roll.rolls[lowest]:
			lowest = i
	var naturals: Array[int] = []
	naturals.assign(roll.natural_rolls)
	var adjusted: Array[int] = []
	adjusted.assign(roll.rolls)
	var old := naturals[lowest]
	var new_value := dice.roll_die(roll.expression.sides)
	naturals[lowest] = new_value
	adjusted[lowest] = maxi(new_value, result.damage_die_floor)
	set_weapon_damage(result, DiceRoll.new(roll.expression, adjusted, naturals))
	return [old, new_value]


## Dés en plus d'une capacité (Features.extra_damage_dice) : lancés et
## ajoutés aux dégâts de la touche, doublés au critique comme tous les dés
## de l'attaque.
static func roll_extra_damage(result: AttackResult, feature: Feature, extra: DiceExpression, dice: Dice) -> void:
	assert(extra != null, "Dés invalides pour %s" % feature.id)
	if result.critical:
		extra = extra.with_doubled_dice()
	var roll := dice.roll(extra)
	result.extra_damage[feature] = roll
	result.damage += roll.total


static func _apply_roll(result: AttackResult, roll: D20Roll) -> void:
	result.roll = roll
	# 20 naturel : touché automatique et critique. 1 naturel : raté
	# automatique. Sinon, touché si le total atteint la CA.
	if roll.is_natural_20():
		result.hit = true
	elif roll.is_natural_1():
		result.hit = false
	else:
		result.hit = result.total() >= result.target_armor_class
	result.critical = roll.is_natural_20() or (result.hit and result.automatic_critical)


static func _weapon_damage_expression(result: AttackResult) -> DiceExpression:
	var weapon_dice := result.weapon.base_damage()
	assert(weapon_dice != null, "Dés de dégâts invalides pour %s : %s" % [result.weapon.id, result.weapon.damage_dice])
	var modifier := result.attacker.damage_modifier(result.weapon)
	# Main libre : pas de modificateur, sauf s'il est négatif.
	if result.off_hand:
		modifier = mini(modifier, 0)
	var expression := weapon_dice.with_modifier(modifier)
	if result.critical:
		expression = expression.with_doubled_dice()
	return expression


static func _roll_weapon_dice(expression: DiceExpression, dice: Dice, die_floor: int) -> DiceRoll:
	var roll := dice.roll(expression)
	if die_floor <= 1:
		return roll
	var adjusted: Array[int] = []
	for value in roll.rolls:
		adjusted.append(maxi(value, die_floor))
	return DiceRoll.new(expression, adjusted, roll.rolls)
