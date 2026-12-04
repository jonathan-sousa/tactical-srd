## Des charges d'un objet magique (la baguette) sont dépensées pour un sort
## préparé (action Préparer avec Magie). `last_charge_roll` : le d20 de la
## dernière charge (0 sinon) ; sur un 1, l'objet tombe en poussière.
class_name ChargesSpentEvent
extends CombatEvent

var combatant: Combatant
var item: MagicItemDef
var charges: int
var charges_left: int
var last_charge_roll: int = 0
var destroyed: bool = false


func _init(p_combatant: Combatant, p_item: MagicItemDef, p_charges: int, p_charges_left: int) -> void:
	combatant = p_combatant
	item = p_item
	charges = p_charges
	charges_left = p_charges_left
