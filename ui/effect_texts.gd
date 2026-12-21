# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Textes de chaque effet (Effect), dans une seule table : son nom, ses
## lignes du journal quand il commence et quand il finit, et ce qu'il fait
## (fiche du combattant). Ajouter un effet, c'est ajouter son entrée ici, et
## son pictogramme à `Icons.effect`.
class_name EffectTexts
extends RefCounted

## Conditions définies par le glossaire des règles (data/glossary) : leur
## définition n'est écrite qu'une fois, là-bas, et la fiche du combattant la
## reprend (voir `description_of`).
const GLOSSARY_IDS: Dictionary[StringName, StringName] = {
	Effect.PRONE: &"prone",
	Effect.GRAPPLED: &"grappled",
	Effect.HIDDEN: &"hidden",
	Effect.CONCENTRATING: &"concentration",
	Effect.POISONED: &"poisoned",
	Effect.CHARMED: &"charmed",
	Effect.FRIGHTENED: &"frightened",
}

## Voir _entries.
static var _table: Dictionary[StringName, EffectTexts] = {}

var name: String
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


static func _entry(p_name: String, p_applied_log: String, p_ended_log: String, p_description: String) -> EffectTexts:
	var entry := EffectTexts.new()
	entry.name = p_name
	entry.applied_log = p_applied_log
	entry.ended_log = p_ended_log
	entry.description = p_description
	return entry


## La table, construite au premier usage : nom, journal au début, journal
## à la fin, description.
static func _entries() -> Dictionary[StringName, EffectTexts]:
	if _table.is_empty():
		_table = {
			Effect.DODGING:
			_entry(
				"Esquive",
				"%s esquive.",
				"%s n'esquive plus.",
				"jusqu'au début de son prochain tour, les attaques contre lui ont le désavantage s'il voit l'attaquant.",
			),
			Effect.DISENGAGED:
			_entry(
				"Désengagé",
				"%s se désengage.",
				"%s n'est plus désengagé.",
				"ses déplacements ne provoquent pas d'attaque d'opportunité jusqu'à la fin de son tour.",
			),
			Effect.SAPPED:
			_entry(
				"Sapé",
				"%s est sapé (Sap) : désavantage à sa prochaine attaque.",
				"%s n'est plus sapé.",
				"désavantage à sa prochaine attaque (Sap), jusqu'au début du prochain tour de qui l'a touché.",
			),
			Effect.SLOWED:
			_entry(
				"Ralenti",
				"%s est ralenti (Slow) : 10 ft (2 cases) de vitesse en moins.",
				"%s n'est plus ralenti.",
				"vitesse réduite de 10 ft, soit 2 cases (Slow), jusqu'au début du prochain tour de qui l'a touché.",
			),
			Effect.HIDDEN:
			_entry(
				"Caché",
				"%s se cache.",
				"%s n'est plus caché.",
				"",
			),
			Effect.PRONE:
			_entry(
				"À terre",
				"%s tombe à terre.",
				"%s se relève.",
				"",
			),
			Effect.VEXED:
			_entry(
				"Exposé (Vex)",
				"%s est exposé (Vex) : avantage à la prochaine attaque de celui qui l'a touché.",
				"%s n'est plus exposé (Vex).",
				"la prochaine attaque de qui l'a touché contre lui a l'avantage (Vex).",
			),
			Effect.HELPED:
			_entry(
				"Distrait",
				"%s est distrait : la prochaine attaque d'un allié contre lui aura l'avantage.",
				"%s n'est plus distrait.",
				"la prochaine attaque d'un allié de l'aidant contre lui a l'avantage (action Aider).",
			),
			Effect.GRAPPLED:
			_entry(
				"Agrippé",
				"%s est agrippé : vitesse 0.",
				"%s n'est plus agrippé.",
				"",
			),
			Effect.SHOCKED:
			_entry(
				"Électrocuté",
				"%s est électrocuté : pas d'attaque d'opportunité avant son prochain tour.",
				"%s n'est plus électrocuté.",
				"ne peut pas faire d'attaque d'opportunité jusqu'au début de son prochain tour (Poigne électrique).",
			),
			Effect.SHIELDED:
			_entry(
				"Bouclier",
				"%s est protégé par Bouclier : +5 à la CA.",
				"%s n'est plus protégé par Bouclier.",
				"+5 à la CA et aucun dégât de Projectile magique, jusqu'au début de son prochain tour (Bouclier).",
			),
			Effect.GUIDED:
			_entry(
				"Éclairé",
				"%s est éclairé : la prochaine attaque contre lui aura l'avantage.",
				"%s n'est plus éclairé.",
				"la prochaine attaque contre lui a l'avantage, qui que soit l'attaquant (Éclair traçant).",
			),
			Effect.INNATE_SORCERY:
			_entry(
				"Sorcellerie innée",
				"%s libère sa Sorcellerie innée : avantage à ses attaques de sort, +1 au DD de ses sorts.",
				"La Sorcellerie innée de %s retombe.",
				"avantage à ses attaques de sort et +1 au DD de ses sorts, pendant une minute (Sorcellerie innée).",
			),
			Effect.READIED:
			_entry(
				"Préparé",
				"%s prépare son action.",
				"%s n'a plus d'action préparée.",
				"une action prête, jouée par sa réaction quand son déclencheur se produit, jusqu'au début de son prochain tour.",
			),
			Effect.ASSISTED:
			_entry(
				"Aidé",
				"%s est aidé.",
				"%s n'est plus aidé.",
				"avantage à son prochain test de la compétence choisie par l'aidant, avant le début du prochain tour de l'aidant (action Aider).",
			),
			Effect.CONCENTRATING:
			_entry(
				"Concentration",
				"%s se concentre sur son sort préparé.",
				"%s relâche sa Concentration : le sort préparé se dissipe.",
				"",
			),
			Effect.POISONED:
			_entry(
				"Empoisonné",
				"%s est empoisonné : désavantage à ses attaques et à ses tests.",
				"%s n'est plus empoisonné.",
				"",
			),
			Effect.CHARMED:
			_entry(
				"Charmé",
				"%s est charmé : il ne peut plus attaquer son charmeur.",
				"%s n'est plus charmé.",
				"",
			),
			Effect.BLESSED:
			_entry(
				"Béni",
				"%s est béni : +1d4 à ses jets d'attaque et de sauvegarde.",
				"%s n'est plus béni.",
				"+1d4 à ses jets d'attaque et de sauvegarde, tant que dure la Concentration du lanceur, une minute au plus (Bénédiction).",
			),
			Effect.SHIELD_OF_FAITH:
			_entry(
				"Bouclier de la foi",
				"%s est protégé par le Bouclier de la foi : +2 à sa CA.",
				"%s n'est plus protégé par le Bouclier de la foi.",
				"+2 à sa CA, tant que dure la Concentration du lanceur, 10 minutes au plus.",
			),
			Effect.DROWSY:
			_entry(
				"Engourdi",
				"%s, engourdi par Sommeil : ni action, ni réaction jusqu'à la fin de son prochain tour.",
				"%s n'est plus engourdi.",
				"ni action, ni action bonus, ni réaction (condition Neutralisé) ; il peut se déplacer. À la fin de son prochain tour, il refait sa sauvegarde : ratée, il s'endort (Sommeil). Des dégâts le réveillent.",
			),
			Effect.ASLEEP:
			_entry(
				"Endormi",
				"%s s'endort.",
				"%s se réveille.",
				"inconscient jusqu'à la fin du sort (Sommeil) : à terre, les attaques contre lui ont l'avantage, critiques au contact. Des dégâts le réveillent.",
			),
			Effect.TURNED:
			_entry(
				"Renvoyé",
				"%s est renvoyé : effrayé et neutralisé, il fuit le Clerc.",
				"%s n'est plus renvoyé.",
				"effrayé et neutralisé par le Renvoi des morts-vivants, pendant une minute : ni action, ni action bonus, ni réaction ; à son tour, il s'éloigne du Clerc autant qu'il peut. Des dégâts y mettent fin, comme un Clerc neutralisé ou mort.",
			),
			Effect.PARALYZED:
			_entry(
				"Paralysé",
				"%s est paralysé : il ne peut plus ni bouger, ni agir.",
				"%s n'est plus paralysé.",
				"paralysé (Immobilisation de personne) : ni déplacement, ni action, ni réaction ; il rate ses sauvegardes de Force et de Dextérité, les attaques contre lui ont l'avantage, critiques au contact. À la fin de chacun de ses tours, il refait sa sauvegarde de Sagesse.",
			),
			Effect.COMMANDED:
			_entry(
				"Injonction",
				"%s reçoit l'Injonction : « À plat ventre ! »",
				"%s obéit à l'Injonction : il se jette à plat ventre, et son tour s'achève.",
				"au début de son prochain tour, il se jette à plat ventre (à terre) et son tour s'achève aussitôt (Injonction).",
			),
			Effect.FRIGHTENED:
			_entry(
				"Effrayé",
				"%s est effrayé : désavantage tant qu'il voit la source de sa peur, dont il ne s'approche plus.",
				"%s n'est plus effrayé.",
				"",
			),
		}
	return _table
