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
