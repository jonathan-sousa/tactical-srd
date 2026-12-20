## Une campagne du récit : le groupe, le premier passage, tous les
## passages (PassageDef, un par fichier) et les aides de jeu (HandoutDef),
## dans son dossier de `res://data/campaigns/`. Le menu propose chaque
## campagne par son titre ; la sauvegarde retient son id.
class_name CampaignDef
extends Resource

## Identifiant stable : le nom du dossier, retenu par la sauvegarde.
@export var id: StringName
## Titre proposé au menu (Nouvelle partie).
@export var title: String = ""
## Une ou deux phrases sous le titre, au menu.
@export_multiline var summary: String = ""
## Rang au menu, du plus petit au plus grand ; la première campagne est
## celle du mode démo quand il n'en nomme pas.
@export var order: int = 0
## Mentions de l'écran Crédits (source, auteurs, licence) ; vide : aucune.
@export_multiline var credits: String = ""
## Texte de licence livré avec le jeu (`res://LICENSES/…`), affiché par
## l'écran Crédits ; vide : aucun.
@export var license_file: String = ""
## Fiches du groupe (CharacterDef.id), dans l'ordre.
@export var party: Array[StringName] = []
@export var first_passage: StringName
@export var passages: Array[PassageDef] = []
@export var handouts: Array[HandoutDef] = []
## Message de l'écran de défaite : il nomme les personnages et le lieu.
@export_multiline var defeat_message: String = ""


## Le passage `passage_id`, ou `null`.
func passage(passage_id: StringName) -> PassageDef:
	for found in passages:
		if found.id == passage_id:
			return found
	return null


## L'aide de jeu `handout_id`, ou `null`.
func handout(handout_id: StringName) -> HandoutDef:
	for found in handouts:
		if found.id == handout_id:
			return found
	return null


## Les aides de jeu de ces ids (StoryRun.handouts), dans le même ordre.
func handouts_of(ids: Array[StringName]) -> Array[HandoutDef]:
	var found: Array[HandoutDef] = []
	for id in ids:
		found.append(handout(id))
	return found


## La fiche `sheet_id` d'un personnage du groupe parti avec la fiche
## `first` : `first` elle-même, ou une fiche que les montées de niveau de la
## campagne lui donnent (StoryEffect LEVEL_UP), l'une après l'autre ; `null`
## si aucune ne porte cet id.
func sheet_of(first: CharacterDef, sheet_id: StringName) -> CharacterDef:
	var sheet := first
	# Une montée par passage au plus : de quoi arrêter une boucle mal écrite.
	for _step in passages.size() + 1:
		if sheet == null or sheet.id == sheet_id:
			return sheet
		sheet = next_sheet(sheet.id)
	return null


## La fiche que prend en montant de niveau le personnage qui a la fiche
## `sheet_id`, ou `null`.
func next_sheet(sheet_id: StringName) -> CharacterDef:
	for found in passages:
		for effect in found.effects:
			if effect.kind == StoryEffect.Kind.LEVEL_UP and effect.to == sheet_id:
				return effect.character
	return null
