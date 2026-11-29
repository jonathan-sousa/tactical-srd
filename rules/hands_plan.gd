## Gestes à faire avant une attaque pour avoir la bonne arme en main (voir
## Hands.for_attack), et ce qu'ils coûtent.
class_name HandsPlan
extends RefCounted

var steps: Array[HandStep] = []
## Raison du refus (code d'Action), vide si l'attaque est possible.
var reason: StringName = &""
## Le premier geste se fait pendant l'attaque (action Attaque : « You can
## either equip or unequip one weapon when you make an attack »).
var during_attack: bool = false
## Un geste prend l'interaction gratuite du tour.
var uses_interaction: bool = false
## Arme lancée : l'exemplaire tenu en main (sinon, il est sorti pendant
## l'attaque, ce que permet la propriété Thrown).
var throws_held: bool = false


func is_possible() -> bool:
	return reason.is_empty()
