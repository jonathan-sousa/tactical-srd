## Abri partiel (SRD « Cover ») : les murets et les créatures sur la ligne
## de tir donnent +2 à la CA. Règles pures sur l'état du combat.
class_name Cover
extends RefCounted

## Abri partiel (SRD « Cover ») : +2 à la CA.
const HALF_COVER_BONUS := 2


## Bonus d'abri de `target` contre une attaque de `attacker` depuis sa case.
static func cover_bonus(state: CombatState, attacker: Combatant, target: Combatant) -> int:
	return cover_between(state, attacker, attacker.position, target, target.position)


## Bonus d'abri de `target` en `to` contre `attacker` en `from` : abri
## partiel si le segment entre les centres des deux cases traverse un muret
## ou la case d'une autre créature vivante, alliée ou ennemie (SRD « Cover »).
## Une créature cachée de l'attaquant ne compte pas : il ignore qu'elle est
## là. Les obstacles, eux, sont un abri total : on ne peut pas viser à
## travers (voir `has_line_of_sight_to`). Écart : voir docs/rules-deviations.md.
static func cover_between(
	state: CombatState, attacker: Combatant, from: Vector2i, target: Combatant, to: Vector2i
) -> int:
	return HALF_COVER_BONUS if not cover_cells_between(state, attacker, from, target, to).is_empty() else 0


## Cases qui donnent un abri à `target` contre `attacker` (murets et
## créatures sur la ligne de tir), pour les montrer au joueur.
static func cover_cells(state: CombatState, attacker: Combatant, target: Combatant) -> Array[Vector2i]:
	return cover_cells_between(state, attacker, attacker.position, target, target.position)


static func cover_cells_between(
	state: CombatState, attacker: Combatant, from: Vector2i, target: Combatant, to: Vector2i
) -> Array[Vector2i]:
	var screens: Array[Vector2i] = state.encounter.low_walls.duplicate()
	for combatant in state.combatants:
		if (
			combatant == attacker
			or combatant == target
			or combatant.is_dead
			or Stealth.is_hidden_from(state, combatant, attacker)
		):
			continue
		screens.append(combatant.position)
	var crossed: Array[Vector2i] = []
	for cell in screens:
		if LineOfSight.crosses_any(from, to, [cell]):
			crossed.append(cell)
	return crossed
