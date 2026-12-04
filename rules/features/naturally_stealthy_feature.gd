## Discrétion naturelle du Halfelin (SRD « Naturally Stealthy ») : il peut
## se cacher derrière une créature d'au moins une taille de plus que lui.
## Une telle créature, vivante, sur la ligne de vue le cache.
class_name NaturallyStealthyFeature
extends Feature


func conceals(state: CombatState, hider: Combatant, observer: Combatant, cell: Vector2i) -> bool:
	var screens: Array[Vector2i] = []
	for combatant in state.combatants:
		if (
			combatant != hider
			and combatant != observer
			and not combatant.is_dead
			and combatant.definition.size > hider.definition.size
		):
			screens.append(combatant.position)
	return LineOfSight.crosses_any(observer.position, cell, screens)
