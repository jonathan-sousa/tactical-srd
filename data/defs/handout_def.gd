## Une aide de jeu du récit : un document que le groupe trouve (une lettre,
## un registre, un journal) et peut relire à tout moment. Un fichier par
## document, dans le dossier `handouts/` de sa campagne (CampaignDef), donné
## par un effet de passage (StoryEffect GIVE_HANDOUT).
class_name HandoutDef
extends Resource

## Identifiant stable, écrit dans la sauvegarde (documents reçus).
@export var id: StringName
@export var title: String
@export_multiline var text: String
