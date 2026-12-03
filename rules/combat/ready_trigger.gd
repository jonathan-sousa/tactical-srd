## Le déclencheur d'une action préparée qui vient de se produire : qui avait
## préparé son action, et l'ennemi qui l'a déclenchée (voir
## Readying.next_ready_trigger).
class_name ReadyTrigger
extends RefCounted

var readier: Combatant
var enemy: Combatant


func _init(p_readier: Combatant, p_enemy: Combatant) -> void:
	readier = p_readier
	enemy = p_enemy
