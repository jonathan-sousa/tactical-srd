## Un sort de soins (Soins, Mot de guérison) rend des PV à une créature
## (voir HealingSpells). À 0 PV, elle reprend connaissance.
class_name SpellHealedEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
var spell: SpellDef
var roll: DiceRoll
## PV réellement rendus (le jet peut dépasser le maximum).
var amount: int
var hp_after: int
## Emplacements de sort restants après celui-ci.
var slots_left: int
## Capacité qui l'a fait lancer sans emplacement (Magic Initiate), `null`
## s'il a pris un emplacement.
var free_cast: Feature = null


func _init(
	p_combatant: Combatant, p_target: Combatant, p_spell: SpellDef, p_roll: DiceRoll, p_amount: int, p_slots_left: int
) -> void:
	combatant = p_combatant
	target = p_target
	spell = p_spell
	roll = p_roll
	amount = p_amount
	hp_after = p_target.hp
	slots_left = p_slots_left


## La créature était à 0 PV : elle reprend connaissance.
func woke() -> bool:
	return amount > 0 and hp_after == amount
