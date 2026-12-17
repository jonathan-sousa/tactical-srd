# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Textes de l'écran du récit : la boîte des répliques, les choix d'un
## passage, qui tente un test et les questions de ce test, la bourse du
## groupe.
class_name StoryTexts
extends RefCounted

const HINT := "Clic ou Entrée pour continuer"
const SKIP := "Passer (Tab)"
const HISTORY := "Historique (H)"
const HISTORY_CLOSE := "Fermer l'historique (H)"
const WHO_ROLLS := "Qui s'en charge ?"
const BACK := "Retour (Échap)"


## Le bouton d'un choix : son texte, pour un test la compétence et la
## difficulté, et son prix : « Fouiller les caisses (Perception, DD 10) »,
## « Payer le passeur (5 po) ».
static func choice_label(choice: ChoiceDef) -> String:
	var details: PackedStringArray = []
	if choice.has_test():
		details.append("%s, DD %d" % [skill_name(choice.skill), choice.dc])
	if choice.cost > 0:
		details.append(gold(choice.cost))
	if details.is_empty():
		return choice.text
	return "%s (%s)" % [choice.text, " ; ".join(details)]


## « 12 po ».
static func gold(amount: int) -> String:
	return "%d po" % amount


## « Bourse : 12 po ».
static func purse(amount: int) -> String:
	return "Bourse : %s" % gold(amount)


## Ce que dit le narrateur d'un effet du passage sur la bourse : « Le groupe
## gagne 20 po. », « Le groupe paie 5 po. » ; vide pour un autre effet.
static func gold_line(effect: StoryEffect) -> String:
	match effect.kind:
		StoryEffect.Kind.GAIN_GOLD:
			return "Le groupe gagne %s." % gold(effect.gold)
		StoryEffect.Kind.PAY_GOLD:
			return "Le groupe paie %s." % gold(effect.gold)
	return ""


## Le bouton d'un personnage qui peut tenter le test : « Roublard : 75 % »,
## puis l'allié qui l'aide, « aidé par Guerrier ».
static func roller_option(roller: CharacterDef, chance: float, helper: CharacterDef) -> String:
	var option := "%s : %s" % [roller.display_name, Texts.percent(chance)]
	if helper != null:
		option += ", aidé par %s" % helper.display_name
	return option


## La question d'un test en cours : la Chance du Halfelin sur un 1, ou
## l'Inspiration héroïque après un échec.
static func check_prompt(check: SkillCheck) -> String:
	var summary := "%s : %s" % [check.definition.display_name, check_summary(check)]
	if check.question == SkillCheck.Question.LUCK:
		var luck := check.definition.feature(Feature.HALFLING_LUCK)
		return "%s.\n%s : relancer le 1 ? (le nouveau jet s'impose)" % [summary, luck.display_name]
	return "%s.\nRelancer le d20 grâce à l'%s ?" % [summary, Texts.HEROIC_INSPIRATION.to_lower()]


## « Perception : 14 contre DD 10, réussi ».
static func check_summary(check: SkillCheck) -> String:
	var test := check.test
	var outcome := "réussi" if test.is_success() else "raté"
	return "%s : %d contre DD %d, %s" % [skill_name(test.label), test.total(), test.target_number, outcome]


static func skill_name(skill: StringName) -> String:
	return Texts.SKILL_NAMES.get(skill, str(skill))
