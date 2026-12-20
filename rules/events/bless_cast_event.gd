## Bénédiction est lancée : ses cibles ajoutent 1d4 à leurs jets d'attaque
## et de sauvegarde tant que dure la Concentration du lanceur.
class_name BlessCastEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var targets: Array[Combatant]
var slots_left: int
var free_cast: Feature = null


func _init(p_combatant: Combatant, p_spell: SpellDef, p_targets: Array[Combatant], p_slots_left: int) -> void:
	combatant = p_combatant
	spell = p_spell
	targets = p_targets.duplicate()
	slots_left = p_slots_left
