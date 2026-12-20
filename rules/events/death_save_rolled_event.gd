## Un jet contre la mort, ou un échec dû à des dégâts subis à 0 PV.
## `successes` et `failures` sont les compteurs après le jet.
class_name DeathSaveRolledEvent
extends CombatEvent

var combatant: Combatant
## Jet contre la mort, sans bonus ; `null` si l'échec vient de dégâts subis
## à 0 PV.
var roll: D20Roll
## Échecs dus à des dégâts : deux sur un coup critique.
var critical: bool
var successes: int
var failures: int
## 20 naturel : le combattant regagne 1 PV et reprend connaissance.
var revived: bool
## Jet réussi (10 ou plus) ; faux pour un échec dû à des dégâts.
var success: bool = false
## Un 1 a été relancé grâce à la Chance du Halfelin (`roll` est le nouveau jet).
var lucky: bool = false
## Le d4 de Bénédiction ajouté au d20 ; 0 sans Bénédiction.
var blessing: int = 0


func _init(p_combatant: Combatant, p_roll: D20Roll, p_critical: bool = false, p_revived: bool = false) -> void:
	combatant = p_combatant
	roll = p_roll
	critical = p_critical
	revived = p_revived
	successes = p_combatant.death_save_successes
	failures = p_combatant.death_save_failures
