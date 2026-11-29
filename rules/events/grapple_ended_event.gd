## Une prise prend fin : `target` n'est plus agrippé par `grappler`.
class_name GrappleEndedEvent
extends CombatEvent

## La cible s'est libérée (action, test d'Athlétisme ou d'Acrobaties).
const ESCAPED := &"escaped"
## L'agrippeur a lâché prise.
const RELEASED := &"released"
## L'agrippeur est neutralisé (Incapacitated) : inconscient, mort.
const GRAPPLER_DOWN := &"grappler_down"
## Ils ne sont plus à portée l'un de l'autre (cible repoussée).
const DISTANCE := &"distance"

var target: Combatant
var grappler: Combatant
var reason: StringName


func _init(p_target: Combatant, p_grappler: Combatant, p_reason: StringName) -> void:
	target = p_target
	grappler = p_grappler
	reason = p_reason
