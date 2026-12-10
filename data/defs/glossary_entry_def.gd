## Un mot du glossaire des règles : son nom, les formes sous lesquelles il
## apparaît dans les textes du jeu, et sa définition, adaptée du glossaire
## des règles du SRD 5.2.1 (CC-BY 4.0). L'interface souligne ces formes et
## ouvre la définition au survol (voir Glossary et GlossaryLayer).
class_name GlossaryEntryDef
extends Resource

## Identifiant stable, égal au nom du fichier.
@export var id: StringName
## Titre de la bulle (« Attaque d'opportunité »).
@export var display_name: String
## Formes repérées dans les textes. Une forme en minuscule vaut aussi avec
## une majuscule initiale (début de phrase) ; une forme qui commence par une
## majuscule ne vaut que telle quelle (« Aider » est l'action, pas le verbe).
@export var forms: PackedStringArray = []
## La définition, en quelques phrases. Ses propres mots du glossaire sont
## soulignés à leur tour.
@export_multiline var description: String
