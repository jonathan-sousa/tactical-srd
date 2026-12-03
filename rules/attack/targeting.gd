## Qui voit qui, et qui peut atteindre qui : allonge, portée des armes
## (normale ou longue), ligne de vue et distance. Règles pures sur l'état
## du combat.
class_name Targeting
extends RefCounted

## Nature d'une attaque selon l'arme et la distance : au corps à corps (dans
## l'allonge), à distance (tir ou lancer, dans la portée longue), ou
## impossible.
enum AttackKind { NONE, MELEE, RANGED }


## Allonge de l'arme en cases : 5 ft = cases adjacentes, diagonales comprises.
static func is_within_reach(attacker: Combatant, target: Combatant, weapon: WeaponDef) -> bool:
	return is_cell_within_reach(attacker, target.position, weapon)


@warning_ignore("integer_division")
static func is_cell_within_reach(attacker: Combatant, cell: Vector2i, weapon: WeaponDef) -> bool:
	var reach := maxi(weapon.reach_feet / Movement.FEET_PER_SQUARE, 1)
	return GridPathfinder.chebyshev(attacker.position, cell) <= reach


## `observer` voit-il `target` ? Il doit être conscient, avoir une ligne
## de vue dégagée, et `target` ne doit pas être caché de lui (condition
## Invisible).
static func can_see(state: CombatState, observer: Combatant, target: Combatant) -> bool:
	if observer.is_down() or Stealth.is_hidden_from(state, target, observer):
		return false
	return state.line_of_sight.is_clear(observer.position, target.position)


## Aucun obstacle entre `observer` et cette case ? Sinon la case est
## derrière un abri total : on ne peut pas la viser.
static func has_line_of_sight_to(state: CombatState, observer: Combatant, cell: Vector2i) -> bool:
	return state.line_of_sight.is_clear(observer.position, cell)


## Distance en pieds entre deux combattants (5 ft par case, diagonales
## comprises).
static func distance_feet(a: Combatant, b: Combatant) -> int:
	return GridPathfinder.chebyshev(a.position, b.position) * Movement.FEET_PER_SQUARE


## Attaque au corps à corps si la cible est dans l'allonge d'une arme de
## corps à corps ; sinon attaque à distance si l'arme se tire ou se lance et
## que la cible est dans sa portée longue.
static func attack_kind(attacker: Combatant, target: Combatant, weapon: WeaponDef) -> AttackKind:
	return attack_kind_at(attacker, target.position, weapon)


## Même chose pour une case visée (attaque à l'aveugle).
static func attack_kind_at(attacker: Combatant, cell: Vector2i, weapon: WeaponDef) -> AttackKind:
	if weapon.kind == WeaponDef.Kind.MELEE and is_cell_within_reach(attacker, cell, weapon):
		return AttackKind.MELEE
	var distance := GridPathfinder.chebyshev(attacker.position, cell) * Movement.FEET_PER_SQUARE
	if weapon.has_range() and distance <= weapon.range_long_feet:
		return AttackKind.RANGED
	return AttackKind.NONE
