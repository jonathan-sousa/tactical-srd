## Prévision d'une attaque, avant de la lancer : chances de toucher, dégâts
## possibles, avantage ou désavantage. Sert aux aides de survol ; la
## présentation affiche ces nombres sans rien recalculer.
##
## Fonction pure : aucun dé n'est lancé, rien n'est modifié.
class_name AttackEstimate
extends RefCounted

## Chance de toucher, de 0.0 à 1.0 (20 naturel toujours touché, 1 naturel
## toujours raté).
var hit_chance: float
## Chance d'un coup critique, de 0.0 à 1.0.
var critical_chance: float
## Dégâts d'une touche, du plus petit au plus grand jet. Contre une cible
## inconsciente au contact, toute touche est critique : ce sont alors les
## dégâts d'un critique.
var damage_min: int
var damage_max: int
## Dégâts de la maîtrise Graze sur un échec, 0 sinon.
var graze_damage: int
## Bonus d'abri de la cible (0 ou +2), compté dans `hit_chance`.
var cover_bonus: int
## Cases qui donnent cet abri (murets, créatures sur la ligne de tir).
var cover_cells: Array[Vector2i] = []
## Capacités dont les dés s'ajouteraient sur une touche (Attaque sournoise),
## comptés dans les dégâts.
var extra_damage: Array[Feature] = []
var advantage: AdvantageResult


## `off_hand` : attaque de la main libre (voir WeaponDamage.modifier).
static func of(
	state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef, off_hand: bool = false
) -> AttackEstimate:
	var estimate := AttackEstimate.new()
	estimate.advantage = AdvantageResolver.for_attack(state, attacker, target, weapon)
	var mode := estimate.advantage.mode
	estimate.cover_cells = Cover.cover_cells(state, attacker, target)
	estimate.cover_bonus = Cover.HALF_COVER_BONUS if not estimate.cover_cells.is_empty() else 0
	var armor_class := ArmorClass.of(state, target) + estimate.cover_bonus
	# Béni : la moyenne sur les quatre faces du d4 de Bénédiction.
	var blessing_faces := BlessSpell.bonus_faces(state, attacker)
	estimate.hit_chance = 0.0
	for blessing in blessing_faces:
		var single := _single_hit_chance(attacker.attack_bonus(weapon) + blessing, armor_class)
		estimate.hit_chance += _with_mode(single, mode) / blessing_faces.size()
	var always_critical := AttackSequence.is_automatic_critical(attacker, target)
	estimate.critical_chance = estimate.hit_chance if always_critical else _with_mode(1.0 / 20.0, mode)

	var ranged := Targeting.attack_kind(attacker, target, weapon) == Targeting.AttackKind.RANGED
	var dice := WeaponDamage.dice(attacker, weapon, ranged)
	var count := dice.count * (2 if always_critical else 1)
	var lowest_die := mini(Features.weapon_die_floor(attacker, weapon, ranged), dice.sides)
	var modifier := WeaponDamage.modifier(attacker, weapon, off_hand)
	estimate.damage_min = count * lowest_die + dice.modifier + modifier
	estimate.damage_max = count * dice.sides + dice.modifier + modifier

	var extra_damage := Features.extra_damage_dice(state, attacker, target, weapon, mode)
	for feature in extra_damage:
		var extra := extra_damage[feature]
		var extra_count := extra.count * (2 if always_critical else 1)
		estimate.damage_min += extra_count + extra.modifier
		estimate.damage_max += extra_count * extra.sides + extra.modifier
		estimate.extra_damage.append(feature)
	estimate.damage_min = maxi(estimate.damage_min, 0)
	estimate.damage_max = maxi(estimate.damage_max, 0)

	if attacker.definition.masters(weapon) and weapon.mastery == WeaponDef.GRAZE:
		estimate.graze_damage = maxi(modifier, 0)
	return estimate


## Chance de toucher sur un seul d20.
static func _single_hit_chance(attack_bonus: int, armor_class: int) -> float:
	var hits := 1
	for natural in range(2, 20):
		if natural + attack_bonus >= armor_class:
			hits += 1
	return hits / 20.0


## Deux d20 : au moins un réussit (avantage), ou les deux (désavantage).
static func _with_mode(single: float, mode: Dice.RollMode) -> float:
	match mode:
		Dice.RollMode.ADVANTAGE:
			return 1.0 - (1.0 - single) * (1.0 - single)
		Dice.RollMode.DISADVANTAGE:
			return single * single
	return single
