## Condition d'un choix du récit (ChoiceDef) : un drapeau levé, un drapeau
## baissé, ou un objet que porte un personnage du groupe. Un choix dont une
## condition manque est caché (décision du commanditaire, 2026-12-16).
##
## Volontairement sans langage d'expressions : trois sortes de conditions,
## et un choix demande toutes les siennes.
class_name StoryCondition
extends Resource

enum Kind { FLAG_SET, FLAG_CLEAR, ITEM_CARRIED }

@export var kind: StoryCondition.Kind = StoryCondition.Kind.FLAG_SET
## Le drapeau, pour FLAG_SET et FLAG_CLEAR.
@export var flag: StringName
## L'objet, pour ITEM_CARRIED.
@export var item: ItemDef
