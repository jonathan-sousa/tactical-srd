## Un sort, avec ses paramètres du SRD. Seule forme jouée : des fléchettes
## qui frappent sans jet d'attaque (Projectile magique, SRD « Magic
## Missile »). Un sort d'une autre forme apportera ses champs et ses règles.
class_name SpellDef
extends Resource

## Identifiant stable (le nom du fichier dans `res://data/spells`).
@export var id: StringName
@export var display_name: String
## Niveau du sort (1 : lancé avec un emplacement de niveau 1).
@export var level: int = 1
## Portée en pieds : chaque cible doit être vue et à cette distance.
@export var range_feet: int = 120
## Fléchettes au niveau du sort, et fléchettes de plus par niveau au-dessus
## (SRD « Using a Higher-Level Spell Slot »).
@export var darts: int = 3
@export var darts_per_level: int = 1
## Dégâts d'une fléchette, par exemple "1d4+1".
@export var dart_damage: String = "1d4+1"
@export var damage_type: DamageType.Type = DamageType.Type.FORCE


## Fléchettes du sort lancé à ce niveau.
func darts_at(cast_level: int) -> int:
	return darts + (cast_level - level) * darts_per_level
