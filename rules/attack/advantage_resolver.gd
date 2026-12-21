## Avantage et désavantage d'une attaque (SRD 5.2.1, « Advantage/Disadvantage »).
##
## Le résolveur rassemble toutes les sources, puis applique la règle : les
## sources ne se cumulent pas (deux d20 au plus) et un avantage annule un
## désavantage, quel que soit le nombre de chaque côté.
##
## Chaque nouvelle source s'ajoute ici, au même endroit, avec son code de
## raison.
class_name AdvantageResolver
extends RefCounted

## La cible esquive (action Esquiver) et voit l'attaquant.
const TARGET_DODGING := &"target_dodging"
## L'attaquant a été touché par une arme à maîtrise Sap.
const ATTACKER_SAPPED := &"attacker_sapped"
## Attaque à distance au-delà de la portée normale.
const LONG_RANGE := &"long_range"
## Attaque à distance avec un ennemi au contact qui voit l'attaquant.
const ENEMY_NEARBY := &"enemy_nearby"
## L'attaquant est caché : la cible ne le voit pas (condition Invisible).
const ATTACKER_HIDDEN := &"attacker_hidden"
## L'attaquant ne voit pas la cible, cachée : il vise une case à l'aveugle.
const TARGET_UNSEEN := &"target_unseen"
## La cible est inconsciente (à 0 PV).
const TARGET_UNCONSCIOUS := &"target_unconscious"
## La cible est paralysée (condition Paralyzed).
const TARGET_PARALYZED := &"target_paralyzed"
## La cible est à terre et l'attaquant à 5 ft (avantage) ou plus loin
## (désavantage).
const TARGET_PRONE := &"target_prone"
const TARGET_PRONE_FAR := &"target_prone_far"
## L'attaquant est à terre.
const ATTACKER_PRONE := &"attacker_prone"
## L'attaquant a touché la cible avec une arme à maîtrise Vex.
const TARGET_VEXED := &"target_vexed"
## Attaque de sort sous Sorcellerie innée.
const INNATE_SORCERY := &"innate_sorcery"
## Pack Tactics : un allié de l'attaquant, debout, est à 5 ft de la cible.
const PACK_TACTICS := &"pack_tactics"
## La cible a été touchée par Éclair traçant.
const TARGET_GUIDED := &"target_guided"
## Un allié de l'attaquant a distrait la cible (action Aider).
const TARGET_DISTRACTED := &"target_distracted"
## L'attaquant est agrippé et vise un autre que son agrippeur.
const ATTACKER_GRAPPLED := &"attacker_grappled"
## L'attaquant est empoisonné (condition Empoisonné).
const ATTACKER_POISONED := &"attacker_poisoned"
## L'attaquant est effrayé et voit la source de sa peur (condition Effrayé).
const ATTACKER_FRIGHTENED := &"attacker_frightened"
## Arme Lourde sans la caractéristique : Force sous 13 pour une arme de
## corps à corps, Dextérité sous 13 pour une arme à distance.
const HEAVY_WEAPON := &"heavy_weapon"


static func for_attack(
	state: CombatState, attacker: Combatant, target: Combatant, weapon: WeaponDef
) -> AdvantageResult:
	var result := AdvantageResult.new()
	if Stealth.is_hidden_from(state, attacker, target):
		result.advantages.append(ATTACKER_HIDDEN)
	if Stealth.is_hidden_from(state, target, attacker):
		result.disadvantages.append(TARGET_UNSEEN)
	if target.is_down():
		result.advantages.append(TARGET_UNCONSCIOUS)
	elif target.paralyzed:
		result.advantages.append(TARGET_PARALYZED)
	if Effects.has_effect(state, target, Effect.PRONE):
		if Targeting.distance_feet(attacker, target) <= Movement.FEET_PER_SQUARE:
			result.advantages.append(TARGET_PRONE)
		else:
			result.disadvantages.append(TARGET_PRONE_FAR)
	if Effects.has_effect(state, attacker, Effect.PRONE):
		result.disadvantages.append(ATTACKER_PRONE)
	# Esquiver ne protège que si la cible voit l'attaquant, et pas si elle
	# est neutralisée ou à vitesse 0 (agrippée).
	if (
		Effects.has_effect(state, target, Effect.DODGING)
		and Targeting.can_see(state, target, attacker)
		and Movement.speed_in_squares(state, target) > 0
	):
		result.disadvantages.append(TARGET_DODGING)
	var helped := Effects.effect_on(state, target, Effect.HELPED)
	if helped != null and helped.source != attacker and helped.source.side == attacker.side:
		result.advantages.append(TARGET_DISTRACTED)
	if Effects.has_effect_from(state, target, Effect.VEXED, attacker):
		result.advantages.append(TARGET_VEXED)
	if Effects.has_effect(state, target, Effect.GUIDED):
		result.advantages.append(TARGET_GUIDED)
	if weapon.spell != null and Effects.has_effect(state, attacker, Effect.INNATE_SORCERY):
		result.advantages.append(INNATE_SORCERY)
	if attacker.definition.has_feature(Feature.PACK_TACTICS) and state.has_ally_next_to(attacker, target):
		result.advantages.append(PACK_TACTICS)
	var grapplers := Grappling.grapplers_of(state, attacker)
	if not grapplers.is_empty() and not grapplers.has(target):
		result.disadvantages.append(ATTACKER_GRAPPLED)
	if Effects.has_effect(state, attacker, Effect.SAPPED):
		result.disadvantages.append(ATTACKER_SAPPED)
	if Effects.has_effect(state, attacker, Effect.POISONED):
		result.disadvantages.append(ATTACKER_POISONED)
	if Conditions.sees_fear_source(state, attacker):
		result.disadvantages.append(ATTACKER_FRIGHTENED)
	if is_too_heavy(attacker, weapon):
		result.disadvantages.append(HEAVY_WEAPON)
	if Targeting.attack_kind(attacker, target, weapon) == Targeting.AttackKind.RANGED:
		if Targeting.distance_feet(attacker, target) > weapon.range_normal_feet:
			result.disadvantages.append(LONG_RANGE)
		if not state.enemies_next_to(attacker).is_empty():
			result.disadvantages.append(ENEMY_NEARBY)
	result.mode = combine(result.advantages.size(), result.disadvantages.size())
	return result


## Propriété Lourde (SRD « Heavy ») : désavantage avec une arme Lourde « if
## it's a Melee weapon and your Strength score isn't at least 13 or if it's
## a Ranged weapon and your Dexterity score isn't at least 13 ».
static func is_too_heavy(attacker: Combatant, weapon: WeaponDef) -> bool:
	if not weapon.has_property(WeaponDef.HEAVY):
		return false
	var score := attacker.definition.dexterity if weapon.kind == WeaponDef.Kind.RANGED else attacker.definition.strength
	return score < WeaponDef.HEAVY_MINIMUM_SCORE


## Règle du SRD : au moins un avantage et au moins un désavantage
## s'annulent ; sinon, un seul des deux s'applique, une seule fois.
static func combine(advantage_count: int, disadvantage_count: int) -> Dice.RollMode:
	if advantage_count > 0 and disadvantage_count == 0:
		return Dice.RollMode.ADVANTAGE
	if disadvantage_count > 0 and advantage_count == 0:
		return Dice.RollMode.DISADVANTAGE
	return Dice.RollMode.NORMAL
