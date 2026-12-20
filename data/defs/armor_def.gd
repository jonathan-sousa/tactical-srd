## Une armure ou un bouclier (SRD « Armor ») : la CA qu'elle donne, et ce
## qu'elle impose. Elle est portée d'un bout à l'autre du combat : elle ne se
## range pas dans les objets que l'on tient ou ramasse (ItemDef).
class_name ArmorDef
extends Resource

## Légère : CA de base + modificateur de Dextérité. Intermédiaire : + le
## modificateur de Dextérité, 2 au plus. Lourde : la CA de base seule.
## Bouclier : `base_armor_class` est ce qu'il ajoute à la CA (+2).
enum Category { LIGHT, MEDIUM, HEAVY, SHIELD }

## Modificateur de Dextérité au plus, sous une armure intermédiaire.
const MEDIUM_DEXTERITY_CAP := 2

## Identifiant stable (le nom du fichier dans `res://data/armor`).
@export var id: StringName
@export var display_name: String
@export var category: Category = Category.LIGHT
@export var base_armor_class: int = 11
## Désavantage aux tests de Dextérité (Discrétion) qui la porte.
@export var stealth_disadvantage: bool = false
## Force nécessaire pour la porter sans perdre de vitesse (0 : aucune).
@export var strength_required: int = 0


## CA de qui la porte, selon son modificateur de Dextérité.
func armor_class_for(dexterity_modifier: int) -> int:
	match category:
		Category.LIGHT:
			return base_armor_class + dexterity_modifier
		Category.MEDIUM:
			return base_armor_class + mini(dexterity_modifier, MEDIUM_DEXTERITY_CAP)
	return base_armor_class
