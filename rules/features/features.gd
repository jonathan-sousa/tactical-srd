## Le moteur interroge les capacités d'un combattant : une fonction par
## accroche de Feature, qui parcourt `definition.features` dans l'ordre de
## la fiche. Classe statique, comme Effects ou Stealth.
##
## Le moteur garde l'ordre des dés et les écritures : il pose la même
## question pour prévoir une attaque (AttackEstimate) et pour la résoudre
## (AttackSequence).
##
## Les capacités d'attaque d'aujourd'hui (Great Weapon Fighting, Savage
## Attacker, Attaque sournoise, dégâts du Gobelin) demandent une arme : un
## jet d'attaque de sort (WeaponDef.spell) n'en profite pas.
class_name Features
extends RefCounted


## Plus petite valeur d'un dé de dégâts de cette arme pour cet attaquant :
## la plus haute que donne une de ses capacités (Great Weapon Fighting : 3).
static func weapon_die_floor(attacker: Combatant, weapon: WeaponDef, ranged: bool) -> int:
	var lowest := 1
	if weapon.spell != null:
		return lowest
	for feature in attacker.definition.features:
		lowest = maxi(lowest, feature.weapon_die_floor(attacker, weapon, ranged))
	return lowest


## Capacité qui fait lancer deux fois les dés de dégâts de cette arme
## (Savage Attacker), ou `null`. Le moteur lance le second jet, note le tour
## et ouvre la décision.
static func rolling_weapon_damage_twice(state: CombatState, attacker: Combatant, weapon: WeaponDef) -> Feature:
	if weapon.spell != null:
		return null
	for feature in attacker.definition.features:
		if not _is_spent(state, attacker, feature) and feature.rolls_weapon_damage_twice(state, attacker, weapon):
			return feature
	return null


## Dés de dégâts que les capacités de l'attaquant ajoutent à une touche
## (Attaque sournoise, dégâts du Gobelin avec l'avantage), par capacité,
## dans l'ordre de la fiche. Le moteur les lance dans cet ordre, les double
## au critique et note le tour des capacités d'une fois par tour.
static func extra_damage_dice(
	state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef, mode: Dice.RollMode
) -> Dictionary[Feature, DiceExpression]:
	var found: Dictionary[Feature, DiceExpression] = {}
	if weapon.spell != null:
		return found
	for feature in attacker.definition.features:
		if _is_spent(state, attacker, feature):
			continue
		var extra := feature.extra_damage_dice(state, attacker, target, weapon, mode)
		if extra != null:
			found[feature] = extra
	return found


## Une de ses capacités lui permet-elle de prendre cette action par une
## action bonus (Nimble Escape : se désengager, se cacher) ?
static func allows_bonus_action(combatant: Combatant, action_id: StringName) -> bool:
	return bonus_action_feature(combatant, action_id) != null


## La capacité qui lui permet de prendre cette action par une action bonus,
## ou `null`.
static func bonus_action_feature(combatant: Combatant, action_id: StringName) -> Feature:
	for feature in combatant.definition.features:
		if feature.allows_bonus_action(action_id):
			return feature
	return null


## Une capacité de `hider` le cache-t-elle à `observer`, s'il était en
## `cell` (Discrétion naturelle : derrière une créature plus grande) ?
static func conceals(state: CombatState, hider: Combatant, observer: Combatant, cell: Vector2i) -> bool:
	for feature in hider.definition.features:
		if feature.conceals(state, hider, observer, cell):
			return true
	return false


## Première décision qu'une capacité du lanceur ouvre sur le d20 de
## `test` (Chance du Halfelin), ou `null`. Le moteur la pose et attend.
static func d20_decision(state: CombatState, test: D20Test) -> PendingDecision:
	for feature in test.combatant.definition.features:
		var decision := feature.d20_decision(state, test)
		if decision != null:
			return decision
	return null


## Première décision qu'une capacité de `owner` ouvre juste après le jet
## d'initiative (Alert), ou `null`. Le moteur interroge les combattants dans
## l'ordre d'initiative.
static func initiative_decision(state: CombatState, owner: Combatant) -> PendingDecision:
	for feature in owner.definition.features:
		var decision := feature.initiative_decision(state, owner)
		if decision != null:
			return decision
	return null


## Une de ses capacités ajoute-t-elle le modificateur aux dégâts de
## l'attaque de la main libre (Combat à deux armes) ?
static func adds_off_hand_modifier(combatant: Combatant) -> bool:
	return combatant.definition.features.any(func(feature: Feature) -> bool: return feature.adds_off_hand_modifier())


## La capacité qui lui donne l'avantage aux jets de sauvegarde de cette
## caractéristique (Ruse gnome), ou `null`.
static func saving_throw_advantage(combatant: Combatant, ability: Abilities.Ability) -> Feature:
	for feature in combatant.definition.features:
		if feature.grants_saving_throw_advantage(ability):
			return feature
	return null


## La capacité qui lui donne l'avantage aux sauvegardes contre cette
## condition, ou `null`.
static func condition_save_advantage(combatant: Combatant, condition: StringName) -> Feature:
	for feature in combatant.definition.features:
		if feature.grants_condition_save_advantage(condition):
			return feature
	return null


## Le sort qu'une de ses capacités lui laisse lancer sans emplacement
## (Initié à la magie), s'il lui en reste l'usage : cette capacité, ou
## `null`.
static func free_cast_feature(combatant: Combatant, spell: SpellDef) -> MagicInitiateFeature:
	for feature in combatant.definition.features:
		var initiate := feature as MagicInitiateFeature
		if initiate != null and initiate.spell.id == spell.id and combatant.uses_left(initiate.id) > 0:
			return initiate
	return null


# Déjà servie ce tour-ci, pour une capacité d'une fois par tour.
static func _is_spent(state: CombatState, combatant: Combatant, feature: Feature) -> bool:
	return feature.once_per_turn and combatant.has_used_on_turn(feature.id, state.turn_count)
