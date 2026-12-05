## Action Magie : Projectile magique lancé depuis une baguette. `targets` et
## `dart_damage` vont de pair, une entrée par fléchette (1d4 + 1 de force).
## Les fléchettes frappent en même temps : chaque cible subit leur somme.
class_name MagicMissileCastEvent
extends CombatEvent

var combatant: Combatant
var item: MagicItemDef
var charges: int
var targets: Array[Combatant] = []
var dart_damage: Array[int] = []
var charges_left: int
## Dernière charge dépensée : le d20 de la baguette (0 sinon) ; sur un 1,
## elle tombe en poussière.
var last_charge_roll: int = 0
var destroyed: bool = false
## Sort préparé, libéré par la réaction : ses charges étaient déjà dépensées.
var readied: bool = false


func _init(
	p_combatant: Combatant,
	p_item: MagicItemDef,
	p_charges: int,
	p_targets: Array[Combatant],
	p_dart_damage: Array[int],
	p_charges_left: int
) -> void:
	combatant = p_combatant
	item = p_item
	charges = p_charges
	targets = p_targets
	dart_damage = p_dart_damage
	charges_left = p_charges_left
