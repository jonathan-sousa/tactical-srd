## Jets de sauvegarde (SRD 5.2.1 « Saving Throws ») : d20 + modificateur
## de la caractéristique, + maîtrise si ce jet est maîtrisé, contre un DD.
## Les six caractéristiques : Force ou Dextérité contre Agripper et Pousser,
## Constitution pour garder sa Concentration (voir Concentration).
##
## - Esquiver donne l'avantage aux jets de Dextérité, sauf neutralisé ou à
##   vitesse 0 (« You lose these benefits if you have the Incapacitated
##   condition or if your Speed is 0 »).
## - Une capacité peut donner l'avantage (Ruse gnome : Intelligence, Sagesse
##   et Charisme ; Résistance naine contre l'état Empoisonné, Fey Ancestry
##   contre l'état Charmé).
## - Inconscient : échec automatique en Force et en Dextérité.
##
## Contre Agripper et Pousser, la cible choisit entre Force et Dextérité
## (« it chooses which ») : on prend pour elle le jet qui a le plus de
## chances de réussir.
##
## Le jet lui-même est `roll` ; les autres fonctions ne lancent ni ne
## modifient rien (chances affichées, choix de la cible).
class_name SavingThrows
extends RefCounted


## Bonus au jet de sauvegarde.
static func bonus(combatant: Combatant, ability: Abilities.Ability) -> int:
	return combatant.definition.saving_throw_bonus(ability)


## Avantage ou désavantage du jet. `reason` : ce que le jet évite (une
## condition de Conditions.ON_HIT…), vide si cela ne change rien.
static func mode(
	state: CombatState, combatant: Combatant, ability: Abilities.Ability, reason: StringName = &""
) -> Dice.RollMode:
	if (
		ability == Abilities.Ability.DEXTERITY
		and Effects.has_effect(state, combatant, Effect.DODGING)
		and Movement.speed_in_squares(state, combatant) > 0
	):
		return Dice.RollMode.ADVANTAGE
	if Features.saving_throw_advantage(combatant, ability) != null:
		return Dice.RollMode.ADVANTAGE
	if not reason.is_empty() and Features.condition_save_advantage(combatant, reason) != null:
		return Dice.RollMode.ADVANTAGE
	return Dice.RollMode.NORMAL


## Échec automatique (conditions Unconscious et Paralyzed : « You
## automatically fail Strength and Dexterity saving throws ») ?
static func auto_fails(combatant: Combatant, ability: Abilities.Ability) -> bool:
	return combatant.is_helpless() and (ability == Abilities.Ability.STRENGTH or ability == Abilities.Ability.DEXTERITY)


## Chance de réussir, de 0.0 à 1.0, avec `cover` en plus (abri contre une
## zone d'effet). Pas de réussite ni d'échec automatique sur un 20 ou un 1 :
## seul le jet d'attaque en a.
static func success_chance(
	state: CombatState, combatant: Combatant, ability: Abilities.Ability, dc: int, cover: int = 0
) -> float:
	if auto_fails(combatant, ability):
		return 0.0
	# Béni : la moyenne sur les quatre faces du d4 de Bénédiction.
	var faces := BlessSpell.bonus_faces(state, combatant)
	var chance := 0.0
	for blessing in faces:
		chance += (
			D20Test.success_chance(bonus(combatant, ability) + cover + blessing, dc, mode(state, combatant, ability))
			/ faces.size()
		)
	return chance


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


## Jet de sauvegarde de `combatant` dans `ability` contre `dc`, demandé par
## `source` (`reason` : Agripper, Pousser, Concentration, zone d'effet ;
## `source` nul pour la Concentration). `cover` : le bonus d'abri, ajouté
## aux sauvegardes de Dextérité contre une zone d'effet (SRD « Cover »). `then` est la suite, selon la réussite :
## Callable(success: bool, dice: Dice) -> Array[CombatEvent]. C'est un test
## d20 : la Chance du Halfelin et l'Inspiration héroïque peuvent le
## suspendre. Inconscient, l'échec en Force et en Dextérité est automatique,
## sans jet.
static func roll(
	state: CombatState,
	combatant: Combatant,
	ability: Abilities.Ability,
	dc: int,
	reason: StringName,
	source: Combatant,
	then: Callable,
	dice: Dice,
	cover: int = 0,
) -> Array[CombatEvent]:
	if auto_fails(combatant, ability):
		var failed: Array[CombatEvent] = [
			SavingThrowRolledEvent.new(combatant, ability, null, 0, dc, false, reason, source)
		]
		failed.append_array(then.call(false, dice))
		return failed
	# Bénédiction : son d4 s'ajoute au jet, lancé avant le d20.
	var blessing := BlessSpell.bonus(state, combatant, dice)
	var test := D20Test.new(
		combatant,
		D20Test.Kind.SAVING_THROW,
		D20Test.SAVE_LABELS[ability],
		mode(state, combatant, ability, reason),
		bonus(combatant, ability) + cover + blessing,
		dc
	)
	test.finish = func(rolled: D20Test, next_dice: Dice) -> Array[CombatEvent]:
		var success := rolled.is_success()
		var event := SavingThrowRolledEvent.new(
			combatant, ability, rolled.roll, rolled.bonus, dc, success, reason, source
		)
		event.lucky = rolled.is_lucky()
		event.cover = cover
		event.blessing = blessing
		var events: Array[CombatEvent] = [event]
		events.append_array(then.call(success, next_dice))
		return events
	return D20Tests.roll(state, test, dice)
