## Les dégâts d'un sort de zone sont lancés, une fois pour toutes les
## créatures prises dedans (voir AreaSpells) : `total` pour celles qui ont
## raté leur sauvegarde, `half()` pour les autres. Ceux d'un sort à
## sauvegarde sur une cible (SaveSpells) : seulement si elle l'a ratée.
class_name SpellDamageRolledEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
## Les dés, dans l'ordre.
var rolls: Array[int] = []
var total: int


func _init(p_combatant: Combatant, p_spell: SpellDef, p_rolls: Array[int], p_total: int) -> void:
	combatant = p_combatant
	spell = p_spell
	rolls = p_rolls
	total = p_total


## Dégâts d'une sauvegarde réussie : la moitié, arrondie vers le bas.
func half() -> int:
	return AreaSpells.half(total)
