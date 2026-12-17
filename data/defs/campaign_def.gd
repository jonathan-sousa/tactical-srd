## Une campagne du récit : le groupe, le premier passage, tous les
## passages (PassageDef, un par fichier) et les aides de jeu (HandoutDef),
## dans son dossier de `res://data/campaigns/`.
class_name CampaignDef
extends Resource

@export var id: StringName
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
