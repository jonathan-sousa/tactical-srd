# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Textes et pastille de chaque effet (Effect), dans une seule table : son
## nom, sa pastille sur le pion (une lettre sur un disque de couleur), ses
## lignes du journal quand il commence et quand il finit, et ce qu'il fait
## (fiche du combattant). Ajouter un effet, c'est ajouter son entrée ici.
class_name EffectTexts
extends RefCounted

## Couleur d'une pastille sans couleur propre.
const DEFAULT_BADGE_COLOR := Color.DIM_GRAY
## Conditions définies par le glossaire des règles (data/glossary) : leur
## définition n'est écrite qu'une fois, là-bas, et la fiche du combattant la
## reprend (voir `description_of`).
const GLOSSARY_IDS: Dictionary[StringName, StringName] = {
	Effect.PRONE: &"prone",
	Effect.GRAPPLED: &"grappled",
	Effect.HIDDEN: &"hidden",
	Effect.CONCENTRATING: &"concentration",
}

## Voir _entries.
static var _table: Dictionary[StringName, EffectTexts] = {}

var name: String
## Pastille sur le pion : une lettre, sur un disque de cette couleur.
var badge: String
var badge_color: Color
## Lignes du journal ; « %s » y est le nom du combattant.
var applied_log: String
var ended_log: String
## Ce que fait l'effet, en clair (SRD 5.2.1), pour la fiche du combattant ;
## vide pour une condition du glossaire (GLOSSARY_IDS).
var description: String


## L'entrée de cet effet, ou `null` pour un effet inconnu.
static func of(id: StringName) -> EffectTexts:
	return _entries().get(id)


## Ce que fait l'effet : sa définition du glossaire pour une condition, sa
## description sinon.
static func description_of(id: StringName) -> String:
	if GLOSSARY_IDS.has(id):
		var entry := Glossary.shared().entry(GLOSSARY_IDS[id])
		return entry.description if entry != null else ""
	var texts := of(id)
	return texts.description if texts != null else ""


## Les effets qui ont une entrée.
static func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(_entries().keys())
	return found


static func _entry(
	p_name: String,
	p_badge: String,
	p_badge_color: Color,
	p_applied_log: String,
	p_ended_log: String,
	p_description: String
) -> EffectTexts:
	var entry := EffectTexts.new()
	entry.name = p_name
	entry.badge = p_badge
	entry.badge_color = p_badge_color
	entry.applied_log = p_applied_log
	entry.ended_log = p_ended_log
	entry.description = p_description
	return entry


## La table, construite au premier usage : nom, pastille, couleur, journal
## au début, journal à la fin, description.
static func _entries() -> Dictionary[StringName, EffectTexts]:
	if _table.is_empty():
		_table = {
			Effect.DODGING:
			_entry(
				"Esquive",
				"E",
				Color(0.3, 0.6, 0.95),
				"%s esquive.",
				"%s n'esquive plus.",
				"jusqu'au début de son prochain tour, les attaques contre lui ont le désavantage s'il voit l'attaquant.",
			),
			Effect.DISENGAGED:
			_entry(
				"Désengagé",
				"D",
				Color(0.45, 0.75, 0.55),
				"%s se désengage.",
				"%s n'est plus désengagé.",
				"ses déplacements ne provoquent pas d'attaque d'opportunité jusqu'à la fin de son tour.",
			),
			Effect.SAPPED:
			_entry(
				"Sapé",
				"S",
				Color(0.65, 0.4, 0.8),
				"%s est sapé (Sap) : désavantage à sa prochaine attaque.",
				"%s n'est plus sapé.",
				"désavantage à sa prochaine attaque (Sap), jusqu'au début du prochain tour de qui l'a touché.",
			),
			Effect.SLOWED:
			_entry(
				"Ralenti",
				"R",
				Color(0.35, 0.7, 0.85),
				"%s est ralenti (Slow) : 10 ft (2 cases) de vitesse en moins.",
				"%s n'est plus ralenti.",
				"vitesse réduite de 10 ft, soit 2 cases (Slow), jusqu'au début du prochain tour de qui l'a touché.",
			),
			Effect.HIDDEN:
			_entry(
				"Caché",
				"C",
				Color(0.4, 0.4, 0.45),
				"%s se cache.",
				"%s n'est plus caché.",
				"",
			),
			Effect.PRONE:
			_entry(
				"À terre",
				"T",
				Color(0.75, 0.55, 0.3),
				"%s tombe à terre.",
				"%s se relève.",
				"",
			),
			Effect.VEXED:
			_entry(
				"Exposé (Vex)",
				"V",
				Color(0.9, 0.45, 0.2),
				"%s est exposé (Vex) : avantage à la prochaine attaque de celui qui l'a touché.",
				"%s n'est plus exposé (Vex).",
				"la prochaine attaque de qui l'a touché contre lui a l'avantage (Vex).",
			),
			Effect.HELPED:
			_entry(
				"Distrait",
				"A",
				Color(0.85, 0.75, 0.25),
				"%s est distrait : la prochaine attaque d'un allié contre lui aura l'avantage.",
				"%s n'est plus distrait.",
				"la prochaine attaque d'un allié de l'aidant contre lui a l'avantage (action Aider).",
			),
			Effect.GRAPPLED:
			_entry(
				"Agrippé",
				"G",
				DEFAULT_BADGE_COLOR,
				"%s est agrippé : vitesse 0.",
				"%s n'est plus agrippé.",
				"",
			),
			Effect.READIED:
			_entry(
				"Préparé",
				"P",
				DEFAULT_BADGE_COLOR,
				"%s prépare son action.",
				"%s n'a plus d'action préparée.",
				"une action prête, jouée par sa réaction quand son déclencheur se produit, jusqu'au début de son prochain tour.",
			),
			Effect.ASSISTED:
			_entry(
				"Aidé",
				"+",
				DEFAULT_BADGE_COLOR,
				"%s est aidé.",
				"%s n'est plus aidé.",
				"avantage à son prochain test de la compétence choisie par l'aidant, avant le début du prochain tour de l'aidant (action Aider).",
			),
			Effect.CONCENTRATING:
			_entry(
				"Concentration",
				"*",
				DEFAULT_BADGE_COLOR,
				"%s se concentre sur son sort préparé.",
				"%s relâche sa Concentration : le sort préparé se dissipe.",
				"",
			),
		}
	return _table
