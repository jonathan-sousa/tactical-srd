## Un passage du récit, façon livre-jeu : un texte, une illustration, des
## effets joués à l'arrivée (StoryEffect), puis des choix (ChoiceDef), ou un
## combat (`encounter`) dont l'issue choisit la suite. Un passage sans choix
## ni combat est une fin. Un passage par fichier `.tres`.
class_name PassageDef
extends Resource

## Identifiant stable : la sauvegarde le retient, les choix le citent.
@export var id: StringName
@export_multiline var text: String
@export var illustration: Texture2D
@export var effects: Array[StoryEffect] = []
@export var choices: Array[ChoiceDef] = []
## Combat qui suit le texte, au lieu des choix.
@export var encounter: EncounterDef
@export var victory_passage: StringName
## Passage après une défaite ; vide : l'écran de défaite (« Réessayer le
## combat »).
@export var defeat_passage: StringName


func is_end() -> bool:
	return choices.is_empty() and encounter == null


## Les passages où ce passage peut mener.
func targets() -> Array[StringName]:
	var found: Array[StringName] = []
	if encounter != null:
		found.append(victory_passage)
		if not defeat_passage.is_empty():
			found.append(defeat_passage)
	for choice in choices:
		found.append_array(choice.targets())
	return found
