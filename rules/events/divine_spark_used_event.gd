## Un Clerc a lancé une Étincelle divine (DivineSparkAction) : soins pour un
## allié ; pour un ennemi, sa sauvegarde et les dégâts suivent.
class_name DivineSparkUsedEvent
extends CombatEvent

var combatant: Combatant
var target: Combatant
## 1d8 + modificateur de Sagesse.
var roll: DiceRoll
## Soins (un allié) plutôt que dégâts (un ennemi).
var healing: bool = false
## PV réellement rendus (le jet peut dépasser le maximum).
var amount: int = 0
var hp_after: int = 0
## Dégâts : leur type, et le DD de la sauvegarde de Constitution.
var damage_type: DamageType.Type = DamageType.Type.RADIANT
var dc: int = 0


func _init(p_combatant: Combatant, p_target: Combatant, p_roll: DiceRoll) -> void:
	combatant = p_combatant
	target = p_target
	roll = p_roll


## Rendu conscient : il était à 0 PV.
func woke() -> bool:
	return healing and amount > 0 and hp_after == amount
