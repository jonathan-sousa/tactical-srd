## Un objet magique à charges qui lance un sort (SRD « Wand of Magic
## Missiles ») : « expend no more than 3 charges to cast Magic Missile from
## it » ; une charge lance le sort à son niveau, chaque charge de plus le
## monte d'un niveau. Les charges restantes se comptent dans
## Combatant.quantities.
class_name MagicItemDef
extends ItemDef

## Charges au départ (7 pour la baguette).
@export var charges: int = 7
## Charges que l'on peut dépenser d'un coup.
@export var max_charges_per_use: int = 3
## La dernière charge dépensée, 1d20 : sur un 1, l'objet tombe en poussière.
@export var crumbles_on_last_charge: bool = true
## Charges dépensées regagnées chaque jour à l'aube (« 1d6+1 » pour la
## baguette), jamais plus que `charges` ; vide : aucune. Le récit fait
## passer une aube avec chaque repos long (voir LongRest).
@export var dawn_recharge: String = ""
@export var spell: SpellDef
