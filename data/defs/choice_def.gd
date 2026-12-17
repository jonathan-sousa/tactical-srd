## Un choix proposé à la fin d'un passage (PassageDef) : aller vers un autre
## passage, ou tenter un test de compétence (SkillCheck) qui mène à un
## passage en cas de réussite et à un autre en cas d'échec. Un test raté
## fait continuer l'histoire, sans relance (décision du commanditaire,
## 2026-12-16).
class_name ChoiceDef
extends Resource

## Ce que lit le joueur.
@export var text: String
## Pièces d'or payées par le groupe en faisant ce choix : sans assez dans
## la bourse, le choix est proposé mais grisé (décision du commanditaire,
## 2026-12-17).
@export var cost: int = 0
## Toutes doivent être remplies pour que le choix soit proposé.
@export var conditions: Array[StoryCondition] = []
## Passage suivant, pour un choix sans test.
@export var target: StringName
## Compétence testée (id de CharacterDef, STEALTH…), vide sans test.
@export var skill: StringName
@export var dc: int = 10
@export var success_passage: StringName
@export var failure_passage: StringName
## Le personnage agit seul : aucun allié ne l'aide (sans quoi un allié qui
## maîtrise la compétence aide d'office).
@export var alone: bool = false


func has_test() -> bool:
	return not skill.is_empty()


## Les passages où ce choix peut mener.
func targets() -> Array[StringName]:
	if has_test():
		return [success_passage, failure_passage]
	return [target]
