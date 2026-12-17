# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Lignes de la console du mode démo et du rejeu (voir Autoplay.report) :
## une sortie d'outil pour le développeur, que le joueur ne voit pas.
##
## Les deux lignes écrites par l'autoload Autoplay restent dans son script :
## un autoload ne cite pas `ui/` (voir tests/architecture_test.gd).
class_name DemoTexts
extends RefCounted

const DEMO_ENDED := "fin de la démo."
const REPLAY_TOO_SHORT := "rejeu : fin de l'enregistrement avant la fin du combat."
const REPLAY_STOPPED := "rejeu : arrêté."
const REPLAY_WITHOUT_OUTCOME := "rejeu : combat terminé (l'enregistrement n'avait pas de résultat)."
const REPLAY_MATCHED := "rejeu : conforme, même résultat que l'enregistrement."
## Raison d'un choix enregistré qu'on ne sait plus relire.
const UNREADABLE_CHOICE := "choix illisible"


## « Résumé : victoire au round 3, Guerrier 7 / 12 PV, Gobelin 0 / 7 PV. »
static func summary(state: CombatState) -> String:
	var standings: Array[String] = []
	for combatant in state.combatants:
		standings.append("%s %d / %d PV" % [combatant.display_name, combatant.hp, combatant.definition.max_hp])
	var result := Texts.VICTORY if state.winner == Combatant.Side.PLAYER else Texts.DEFEAT
	return "Résumé : %s au round %d, %s." % [result.to_lower(), state.round, ", ".join(standings)]


## « Choix : Fouiller les caisses ».
static func story_choice(choice: ChoiceDef) -> String:
	return "Choix : %s" % StoryTexts.choice_label(choice)


## « Test : Roublard, Perception : 14 contre DD 10, réussi ».
static func story_check(check: SkillCheck) -> String:
	return "Test : %s, %s" % [check.definition.display_name, StoryTexts.check_summary(check)]


static func replay_started(record: CombatRecord) -> String:
	return "rejeu : graine %d, %d choix du joueur." % [record.seed_value, record.entries.size()]


## Le choix numéro `number` (compté à partir de 1) ne se joue plus.
static func replay_diverged(number: int, entry: Dictionary, reason: String) -> String:
	return "rejeu : le choix %d (%s) ne correspond plus au combat : %s." % [number, entry, reason]


static func replay_differed(expected: Dictionary, obtained: Dictionary) -> String:
	return "rejeu : DIFFÉRENT de l'enregistrement (%s attendu, %s obtenu)." % [expected, obtained]
