## Sommeil : une créature au contact secoue un dormeur, ou un engourdi, pour
## le tirer du sort (WakeAction). Les EffectEndedEvent suivent.
class_name CombatantWokenEvent
extends CombatEvent

## Celui qu'on réveille.
var combatant: Combatant
## Celui qui le secoue.
var waker: Combatant


func _init(p_combatant: Combatant, p_waker: Combatant) -> void:
	combatant = p_combatant
	waker = p_waker
