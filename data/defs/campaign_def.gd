## Une campagne du récit : le groupe, le premier passage et tous les
## passages (PassageDef, un par fichier), dans son dossier de
## `res://data/campaigns/`.
class_name CampaignDef
extends Resource

@export var id: StringName
## Fiches du groupe (CharacterDef.id), dans l'ordre.
@export var party: Array[StringName] = []
@export var first_passage: StringName
@export var passages: Array[PassageDef] = []
## Message de l'écran de défaite : il nomme les personnages et le lieu.
@export_multiline var defeat_message: String = ""


## Le passage `passage_id`, ou `null`.
func passage(passage_id: StringName) -> PassageDef:
	for found in passages:
		if found.id == passage_id:
			return found
	return null
