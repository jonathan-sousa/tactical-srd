## Plus aucun ennemi debout, mais des personnages meurent encore : le
## combat continue, le temps de les stabiliser (SRD : un mourant fait ses
## jets contre la mort tant qu'on ne l'a pas stabilisé).
class_name AftermathStartedEvent
extends CombatEvent

## Personnages mourants à ce moment-là.
var dying: Array[Combatant] = []


func _init(p_dying: Array[Combatant]) -> void:
	dying = p_dying
