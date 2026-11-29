## Un ennemi d'une rencontre : sa fiche et sa case de départ.
class_name EnemyPlacement
extends Resource

@export var character: CharacterDef
@export var cell: Vector2i
## Armes en main au début du combat, si elles diffèrent de celles de la
## fiche (le gobelin embusqué tient son arc).
@export var held: Array[WeaponDef] = []
