## Un objet que l'on porte, tient, lâche et ramasse : une arme (WeaponDef)
## ou un objet magique (MagicItemDef). Ce qui est commun à tous : son nom et
## ses icônes.
##
## Note Godot : une Resource est un objet de données sérialisable, un peu
## comme un modèle ActiveRecord sans base de données : ses champs `@export`
## apparaissent dans l'éditeur et sont écrits dans un fichier .tres.
## Ce n'est pas un Node : on peut la créer et la tester sans aucune scène.
## Une Resource peut hériter d'une autre, comme une classe Ruby.
class_name ItemDef
extends Resource

## Identifiant stable, utilisé par la sauvegarde et le registre de données.
@export var id: StringName
@export var display_name: String
## Nom court pour les boutons (« Épée »). Vide : `display_name`.
@export var short_name: String
## Icône de la barre de commandes (32 px). Dans les .tres, une AtlasTexture :
## une région d'une planche d'images.
@export var icon: Texture2D
## Image de l'objet posé au sol, sur le plateau. Vide : le plateau le
## dessine lui-même (l'arc).
@export var ground_icon: Texture2D


## Nom pour les boutons : le nom court s'il y en a un.
func button_name() -> String:
	return short_name if not short_name.is_empty() else display_name
