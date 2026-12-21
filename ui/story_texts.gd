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


## Ce que dit le narrateur d'une montée de niveau : « Thorgrim passe au
## niveau 2 (17 PV maximum). » ; vide pour un autre effet.
static func level_up_line(effect: StoryEffect) -> String:
	if effect.kind != StoryEffect.Kind.LEVEL_UP:
		return ""
	var sheet := effect.character
	return "%s passe au niveau %d (%d PV maximum)." % [sheet.display_name, sheet.level, sheet.max_hp]


## Le bouton d'un personnage qui peut tenter le test : « Roublard : 75 % »,
## puis l'allié qui l'aide, « aidé par Guerrier ».
static func roller_option(roller: CharacterDef, chance: float, helper: CharacterDef) -> String:
	var option := "%s : %s" % [roller.display_name, Texts.percent(chance)]
	if helper != null:
		option += ", aidé par %s" % helper.display_name
	return option


## La question d'un test en cours : la Chance du Halfelin sur un 1,
## l'Inspiration héroïque ou l'Esprit tactique après un échec.
static func check_prompt(check: StoryTest) -> String:
	var summary := "%s : %s" % [check.definition.display_name, check_summary(check)]
	if check.question == StoryTest.Question.LUCK:
		var luck := check.definition.feature(Feature.HALFLING_LUCK)
		return "%s.\n%s : relancer le 1 ? (le nouveau jet s'impose)" % [summary, luck.display_name]
	if check.question == StoryTest.Question.TACTICAL_MIND:
		return "%s.\n%s" % [summary, PromptTexts.TACTICAL_MIND_QUESTION]
	return "%s.\nRelancer le d20 grâce à l'%s ?" % [summary, Texts.HEROIC_INSPIRATION.to_lower()]


## « Perception : 14 contre DD 10, réussi », « Sauvegarde de Dextérité : 9
## contre DD 12, raté ».
static func check_summary(check: StoryTest) -> String:
	var test := check.test
	var outcome := "réussi" if test.is_success() else "raté"
	return "%s : %d contre DD %d, %s" % [test_name(test.label), test.total(), test.target_number, outcome]


static func skill_name(skill: StringName) -> String:
	return Texts.SKILL_NAMES.get(skill, str(skill))


## Une aide de jeu trouvée : « Nouveau document : Registre de la
## caravane. »
static func handout_found_line(handout: HandoutDef) -> String:
	return "Nouveau document : %s." % handout.title


## Un jet de sauvegarde contre un danger : « Roublard : Sauvegarde de
## Dextérité : 9 contre DD 12, raté. »
static func save_line(check: StoryTest) -> String:
	return "%s : %s." % [check.definition.display_name, check_summary(check)]


## Les dégâts d'un danger : « Roublard prend 4 dégâts contondants (6 / 10
## PV). » ; sans les PV pour un personnage tombé (`fallen_line`).
static func hazard_damage_line(
	definition: CharacterDef, effect: StoryEffect, damage: int, hp: int, fell: bool
) -> String:
	var line := "%s prend %d dégâts %s" % [definition.display_name, damage, Texts.damage_type(effect.damage_type)]
	if fell:
		return line + "."
	return "%s (%d / %d PV)." % [line, hp, definition.max_hp]


## Hors combat, un personnage à 0 PV est stabilisé et se relève à 1 PV.
static func fallen_line(definition: CharacterDef) -> String:
	return "%s tombe à 0 PV ; stabilisé, il se relève à 1 PV." % definition.display_name


## Le nom d'un test du récit : la compétence, ou le jet de sauvegarde.
static func test_name(label: StringName) -> String:
	return Texts.SKILL_NAMES.get(label, Texts.TEST_NAMES.get(label, str(label)))
