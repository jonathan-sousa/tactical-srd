## Un Clerc a présenté son symbole sacré (TurnUndeadAction) : les
## sauvegardes des morts-vivants visés suivent, une par une.
class_name TurnUndeadUsedEvent
extends CombatEvent

var combatant: Combatant
## Morts-vivants ennemis à portée, dans l'ordre de leurs sauvegardes.
var targets: Array[Combatant] = []
## DD de leur sauvegarde de Sagesse.
var dc: int = 0


func _init(p_combatant: Combatant, p_targets: Array[Combatant], p_dc: int) -> void:
	combatant = p_combatant
	targets = p_targets
	dc = p_dc
