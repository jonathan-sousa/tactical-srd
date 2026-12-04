## Résolution d'un jet d'attaque et de ses dégâts (SRD 5.2.1).
##
## Fonctions pures : elles calculent un résultat sans toucher aux PV. Le
## déroulé complet d'une attaque (dégâts appliqués, maîtrises, relance) est
## dans AttackSequence.
class_name AttackResolver
extends RefCounted

## Great Weapon Fighting : un 1 ou un 2 sur un dé de dégâts compte comme 3.
const GREAT_WEAPON_FIGHTING_MINIMUM := 3


## Attaque complète sans capacité particulière : jet d'attaque, puis dégâts
## si elle touche.
static func resolve(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	dice: Dice,
	mode: Dice.RollMode = Dice.RollMode.NORMAL,
) -> AttackResult:
	var result := roll_attack(attacker, target, weapon, dice, mode)
	if result.is_hit:
		roll_damage(result, dice)
	return result


## Jet d'attaque seul : d20, total, touché ou raté. Pas de dégâts.
## `critical_on_hit` : toute touche est un coup critique. `cover_bonus` :
## abri de la cible, ajouté à sa CA. La Chance du Halfelin n'y est pas : elle
## se décide (voir D20Test).
static func roll_attack(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	dice: Dice,
	mode: Dice.RollMode = Dice.RollMode.NORMAL,
	critical_on_hit: bool = false,
	cover_bonus: int = 0,
) -> AttackResult:
	var result := prepare_attack(attacker, target, weapon, critical_on_hit, cover_bonus)
	_apply_d20(result, dice.roll_d20(mode))
	return result


## Attaque prête à recevoir son d20 (voir `with_d20`) : bonus d'attaque, CA
## de la cible, abri.
static func prepare_attack(
	attacker: Combatant,
	target: Combatant,
	weapon: WeaponDef,
	critical_on_hit: bool = false,
	cover_bonus: int = 0,
) -> AttackResult:
	var result := AttackResult.new()
	result.attacker = attacker
	result.target = target
	result.weapon = weapon
	result.damage_type = weapon.damage_type
	result.critical_on_hit = critical_on_hit
	# Jet d'attaque : d20 + modificateur de caractéristique + maîtrise.
	result.attack_bonus = attacker.attack_bonus(weapon)
	result.cover_bonus = cover_bonus
	result.target_armor_class = target.armor_class() + cover_bonus
	return result


## Même attaque avec un autre d20 (relance de l'Inspiration héroïque).
static func with_d20(previous: AttackResult, d20: D20Roll) -> AttackResult:
	var result := AttackResult.new()
	result.attacker = previous.attacker
	result.target = previous.target
	result.weapon = previous.weapon
	result.damage_type = previous.damage_type
	result.attack_bonus = previous.attack_bonus
	result.target_armor_class = previous.target_armor_class
	result.cover_bonus = previous.cover_bonus
	result.advantage = previous.advantage
	result.is_opportunity = previous.is_opportunity
	result.is_ranged = previous.is_ranged
	result.off_hand = previous.off_hand
	result.readied = previous.readied
	result.critical_on_hit = previous.critical_on_hit
	_apply_d20(result, d20)
	return result


## Dégâts d'une attaque qui touche : dés de l'arme + modificateur. Au
## critique, seuls les dés sont doublés. Avec Savage Attacker, les dés de
## l'arme sont lancés deux fois et le meilleur total est gardé. Si le jet
## d'attaque avait l'avantage, les dés de son AdvantageDamageFeature
## s'ajoutent (doublés eux aussi au critique).
static func roll_damage(
	result: AttackResult, dice: Dice, great_weapon_fighting: bool = false, savage_attacker: bool = false
) -> void:
	var roll := roll_weapon_damage(result, dice, great_weapon_fighting)
	if savage_attacker:
		var second := roll_weapon_damage(result, dice, great_weapon_fighting)
		if second.total > roll.total:
			result.discarded_damage_roll = roll
			roll = second
		else:
			result.discarded_damage_roll = second
	set_weapon_damage(result, roll)
	roll_advantage_damage(result, dice)


## Lance les dés de l'arme d'une touche, modificateur compris (doublés au
## critique, Great Weapon Fighting appliqué). Ne touche pas aux dégâts.
static func roll_weapon_damage(result: AttackResult, dice: Dice, great_weapon_fighting: bool) -> DiceRoll:
	result.great_weapon_fighting = great_weapon_fighting
	return _roll_weapon_dice(_weapon_damage_expression(result), dice, great_weapon_fighting)


## Le jet des dés de l'arme gardé fixe les dégâts de la touche.
static func set_weapon_damage(result: AttackResult, roll: DiceRoll) -> void:
	result.damage_roll = roll
	result.damage = maxi(roll.total, 0)


## Inspiration héroïque sur les dégâts : relance le plus bas des dés de
## l'arme (Great Weapon Fighting s'applique au nouveau dé). Renvoie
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
	adjusted[lowest] = maxi(new_value, GREAT_WEAPON_FIGHTING_MINIMUM) if result.great_weapon_fighting else new_value
	set_weapon_damage(result, DiceRoll.new(roll.expression, adjusted, naturals))
	return [old, new_value]


## Si le jet d'attaque avait l'avantage, les dés de l'AdvantageDamageFeature
## de l'attaquant s'ajoutent (doublés eux aussi au critique).
static func roll_advantage_damage(result: AttackResult, dice: Dice) -> void:
	var feature := result.attacker.definition.feature(Feature.ADVANTAGE_DAMAGE) as AdvantageDamageFeature
	if feature != null and result.d20.mode == Dice.RollMode.ADVANTAGE:
		var extra := DiceExpression.parse(feature.dice)
		assert(extra != null, "Dés invalides pour %s : %s" % [result.attacker.definition.id, feature.dice])
		if result.is_critical:
			extra = extra.with_doubled_dice()
		result.advantage_damage_roll = dice.roll(extra)
		result.damage += result.advantage_damage_roll.total


## Attaque sournoise : ses dés s'ajoutent aux dégâts d'une touche (doublés
## au critique, comme tous les dés de l'attaque).
static func roll_sneak_attack(result: AttackResult, dice: Dice) -> void:
	var feature := result.attacker.definition.feature(Feature.SNEAK_ATTACK) as SneakAttackFeature
	var sneak := DiceExpression.parse(feature.dice)
	assert(sneak != null, "Dés d'Attaque sournoise invalides pour %s" % result.attacker.definition.id)
	if result.is_critical:
		sneak = sneak.with_doubled_dice()
	result.sneak_attack_roll = dice.roll(sneak)
	result.damage += result.sneak_attack_roll.total


static func _apply_d20(result: AttackResult, d20: D20Roll) -> void:
	result.d20 = d20
	result.attack_total = d20.natural + result.attack_bonus
	# 20 naturel : touché automatique et critique. 1 naturel : raté
	# automatique. Sinon, touché si le total atteint la CA.
	if d20.is_natural_20():
		result.is_hit = true
	elif d20.is_natural_1():
		result.is_hit = false
	else:
		result.is_hit = result.attack_total >= result.target_armor_class
	result.is_critical = d20.is_natural_20() or (result.is_hit and result.critical_on_hit)


static func _weapon_damage_expression(result: AttackResult) -> DiceExpression:
	var weapon_dice := result.weapon.base_damage()
	assert(weapon_dice != null, "Dés de dégâts invalides pour %s : %s" % [result.weapon.id, result.weapon.damage_dice])
	var modifier := result.attacker.damage_modifier(result.weapon)
	# Main libre : pas de modificateur, sauf s'il est négatif.
	if result.off_hand:
		modifier = mini(modifier, 0)
	var expression := weapon_dice.with_modifier(modifier)
	if result.is_critical:
		expression = expression.with_doubled_dice()
	return expression


static func _roll_weapon_dice(expression: DiceExpression, dice: Dice, great_weapon_fighting: bool) -> DiceRoll:
	var roll := dice.roll(expression)
	if not great_weapon_fighting:
		return roll
	var adjusted: Array[int] = []
	for value in roll.rolls:
		adjusted.append(maxi(value, GREAT_WEAPON_FIGHTING_MINIMUM))
	return DiceRoll.new(expression, adjusted, roll.rolls)
