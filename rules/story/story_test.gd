## Test d20 hors combat (SRD « D20 Tests ») d'un personnage du groupe :
## - un test de compétence (« Ability Checks ») : une action du récit,
##   Discrétion DD 12 par exemple (`skill_check`) ;
## - un jet de sauvegarde (« Saving Throws ») : un danger du récit,
##   Dextérité DD 12 contre un éboulement (`saving_throw`).
##
## Le même jet qu'en combat (D20Test, sans combattant). Un test de
## compétence prend le bonus de la compétence sur la fiche, le désavantage
## d'une armure qui gêne la Discrétion, l'avantage de l'aide d'un allié (SRD
## « Help », « Assist an Ability Check »), qui s'annulent l'un l'autre. Une
## sauvegarde prend le bonus de sauvegarde de la fiche (maîtrise comprise),
## sans aide : Aider ne vaut que pour les tests de caractéristique. Puis,
## pour les deux, dans l'ordre du
## combat (D20Tests.resume), deux questions au joueur :
## - la Chance du Halfelin, sur un 1 que la relance peut changer ;
## - l'Inspiration héroïque, après un échec ;
## - l'Esprit tactique du Guerrier, après l'échec d'un test de compétence
##   (1d10 en plus, pour une utilisation de Second souffle dépensée s'il
##   réussit alors).
## Le test les pose lui-même (`question`, `answer`) : les fenêtres du combat
## attendent une action de combat. Hors combat, le temps n'est pas compté :
## aider ne coûte pas d'action (docs/rules-deviations.md).
##
## Sur le modèle de ShortRest.take, il modifie le PartyMember (Inspiration
## dépensée), que la sauvegarde garde déjà.
class_name StoryTest
extends RefCounted

## La question qui attend une réponse du joueur, ou NONE quand le test est
## fini.
enum Question { NONE, LUCK, INSPIRATION, TACTICAL_MIND }

var member: PartyMember
var definition: CharacterDef
var test: D20Test
## Le détail du bonus (caractéristique, maîtrise, expertise), pour la carte
## de jet.
var bonus_parts: Array[BonusPart] = []
## Un allié l'aide (avantage).
var helped := false
var question := Question.NONE


## Lance le jet de sauvegarde de `ability` contre `dc` pour `member`. Il
## peut attendre une réponse (`question`) avant d'être fini.
static func saving_throw(
	member: PartyMember, definition: CharacterDef, ability: Abilities.Ability, dc: int, dice: Dice
) -> StoryTest:
	var check := StoryTest.new()
	check.member = member
	check.definition = definition
	check.bonus_parts = definition.saving_throw_bonus_parts(ability)
	check.test = D20Test.new(
		null,
		D20Test.Kind.SAVING_THROW,
		D20Test.save_label(ability),
		Dice.RollMode.NORMAL,
		definition.saving_throw_bonus(ability),
		dc
	)
	check.test.roll = dice.roll_d20(check.test.mode)
	check._ask()
	return check


## Lance le test de `skill` contre `dc` pour `member`. `helped` : un allié
## qui maîtrise la compétence l'aide (`can_help`). Le test peut attendre une
## réponse (`question`) avant d'être fini.
static func skill_check(
	member: PartyMember, definition: CharacterDef, skill: StringName, dc: int, helped: bool, dice: Dice
) -> StoryTest:
	var check := StoryTest.new()
	check.member = member
	check.definition = definition
	check.helped = helped
	check.bonus_parts = definition.skill_bonus_parts(skill)
	check.test = D20Test.new(
		null, D20Test.Kind.ABILITY_CHECK, skill, roll_mode(definition, skill, helped), definition.skill_bonus(skill), dc
	)
	check.test.roll = dice.roll_d20(check.test.mode)
	check._ask()
	return check


## Avantage, désavantage ou jet normal : l'aide d'un allié donne
## l'avantage, une armure qui gêne la Discrétion le désavantage ; les deux
## s'annulent (AdvantageResolver.combine).
static func roll_mode(definition: CharacterDef, skill: StringName, helped: bool) -> Dice.RollMode:
	var armor := definition.armor
	var hindered := skill == CharacterDef.STEALTH and armor != null and armor.stealth_disadvantage
	return AdvantageResolver.combine(1 if helped else 0, 1 if hindered else 0)


## Ce personnage peut-il aider à un test de `skill` ? Il doit maîtriser la
## compétence (SRD « Assist an Ability Check »).
static func can_help(helper: CharacterDef, skill: StringName) -> bool:
	return helper.is_skill_proficient(skill)


## Chance de réussir, de 0.0 à 1.0, sans la Chance ni l'Inspiration : ce que
## l'écran montre à côté de chaque personnage avant le choix.
static func success_chance(definition: CharacterDef, skill: StringName, dc: int, helped: bool) -> float:
	return D20Test.success_chance(definition.skill_bonus(skill), dc, roll_mode(definition, skill, helped))


func is_done() -> bool:
	return question == Question.NONE


## Le test est-il réussi ? Seulement une fois fini.
func is_success() -> bool:
	assert(is_done(), "Le test attend encore une réponse.")
	return test.is_success()


## Répond à la question en cours : `accepted`, relancer le dé.
func answer(accepted: bool, dice: Dice) -> void:
	assert(not is_done(), "Aucune question en attente.")
	if question == Question.LUCK:
		test.luck_used = true
		if accepted:
			test.reroll_one(dice)
	elif question == Question.TACTICAL_MIND:
		test.tactical_mind_used = true
		if accepted:
			test.add_tactical_mind(dice)
			if test.is_success():
				member.resources[Feature.SECOND_WIND] = _second_wind_left() - 1
	else:
		test.inspiration_used = true
		if accepted:
			member.resources[Feature.HEROIC_INSPIRATION] = _inspiration_left() - 1
			test.reroll_lowest(dice)
	_ask()


## La réponse que le jeu donne à la place du joueur (réglage « décider pour
## moi ») : relancer, comme LuckWindow et InspirationWindow. L'Inspiration
## n'est proposée qu'après un échec.
func automatic_answer() -> bool:
	return true


## Pose la question suivante, dans l'ordre de D20Tests.resume, ou finit.
func _ask() -> void:
	if not test.luck_used and definition.has_feature(Feature.HALFLING_LUCK) and test.has_a_one_to_reroll():
		question = Question.LUCK
	elif not test.inspiration_used and _inspiration_left() > 0 and not test.is_success():
		question = Question.INSPIRATION
	elif definition.has_feature(Feature.TACTICAL_MIND) and TacticalMindFeature.offers(test, _second_wind_left()):
		question = Question.TACTICAL_MIND
	else:
		question = Question.NONE


func _inspiration_left() -> int:
	var feature := definition.feature(Feature.HEROIC_INSPIRATION)
	if feature == null:
		return 0
	return member.resources.get(Feature.HEROIC_INSPIRATION, feature.uses_at(definition.level))


func _second_wind_left() -> int:
	var feature := definition.feature(Feature.SECOND_WIND)
	if feature == null:
		return 0
	return member.resources.get(Feature.SECOND_WIND, feature.uses_at(definition.level))
