## Jets de sauvegarde (SRD 5.2.1 « Saving Throws ») : d20 + modificateur
## de la caractéristique, + maîtrise si ce jet est maîtrisé, contre un DD.
##
## - Esquiver donne l'avantage aux jets de Dextérité, sauf neutralisé ou à
##   vitesse 0 (« You lose these benefits if you have the Incapacitated
##   condition or if your Speed is 0 »).
## - Inconscient : échec automatique en Force et en Dextérité.
##
## Contre Agripper et Pousser, la cible choisit entre Force et Dextérité
## (« it chooses which ») : on prend pour elle le jet qui a le plus de
## chances de réussir.
##
## Fonctions pures : rien n'est lancé ni modifié. Le jet lui-même est dans
## CombatState.roll_saving_throw.
class_name SavingThrows
extends RefCounted


## Bonus au jet de sauvegarde.
static func bonus(combatant: Combatant, ability: Abilities.Ability) -> int:
	return combatant.definition.saving_throw_bonus(ability)


## Avantage ou désavantage du jet.
static func mode(state: CombatState, combatant: Combatant, ability: Abilities.Ability) -> Dice.RollMode:
	if (
		ability == Abilities.Ability.DEXTERITY
		and Effects.has_effect(state, combatant, Effect.DODGING)
		and Movement.speed_in_squares(state, combatant) > 0
	):
		return Dice.RollMode.ADVANTAGE
	return Dice.RollMode.NORMAL


## Échec automatique (condition Unconscious : « You automatically fail
## Strength and Dexterity saving throws ») ?
static func auto_fails(combatant: Combatant, ability: Abilities.Ability) -> bool:
	return combatant.is_down() and (ability == Abilities.Ability.STRENGTH or ability == Abilities.Ability.DEXTERITY)


## Chance de réussir, de 0.0 à 1.0. Pas de réussite ni d'échec automatique
## sur un 20 ou un 1 : seul le jet d'attaque en a.
static func success_chance(state: CombatState, combatant: Combatant, ability: Abilities.Ability, dc: int) -> float:
	if auto_fails(combatant, ability):
		return 0.0
	var faces := 0
	for natural in range(1, 21):
		if natural + bonus(combatant, ability) >= dc:
			faces += 1
	var single := faces / 20.0
	match mode(state, combatant, ability):
		Dice.RollMode.ADVANTAGE:
			return 1.0 - (1.0 - single) * (1.0 - single)
		Dice.RollMode.DISADVANTAGE:
			return single * single
	return single


## Force ou Dextérité : celui des deux qui réussit le plus souvent (Force à
## égalité).
static func choice(state: CombatState, combatant: Combatant, dc: int) -> Abilities.Ability:
	var strength := success_chance(state, combatant, Abilities.Ability.STRENGTH, dc)
	var dexterity := success_chance(state, combatant, Abilities.Ability.DEXTERITY, dc)
	return Abilities.Ability.DEXTERITY if dexterity > strength else Abilities.Ability.STRENGTH


## Chance que la cible rate sa sauvegarde contre Agripper ou Pousser, avec
## le jet qu'elle choisira.
static func fail_chance(state: CombatState, combatant: Combatant, dc: int) -> float:
	return 1.0 - success_chance(state, combatant, choice(state, combatant, dc), dc)
