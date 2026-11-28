## Une attaque non létale laisse la cible à 1 PV, assommée : inconsciente,
## à terre, sans jet contre la mort (SRD « Knocking Out a Creature »).
class_name CombatantKnockedOutEvent
extends CombatEvent

var combatant: Combatant


func _init(p_combatant: Combatant) -> void:
	combatant = p_combatant
