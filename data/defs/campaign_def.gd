## Une campagne du récit : le groupe, le premier passage et tous les
## passages (PassageDef, un par fichier). Remplacera StoryDef avec la scène
## du récit (jalon L3).
class_name CampaignDef
extends Resource

@export var id: StringName
## Fiches du groupe (CharacterDef.id), dans l'ordre.
@export var party: Array[StringName] = []
@export var first_passage: StringName
@export var passages: Array[PassageDef] = []


## Le passage `passage_id`, ou `null`.
func passage(passage_id: StringName) -> PassageDef:
	for found in passages:
		if found.id == passage_id:
			return found
	return null
