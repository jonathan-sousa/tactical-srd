## Attaques d'opportunité (SRD « Opportunity Attacks ») : qui peut en
## faire une quand un combattant quitte son allonge, avec quelle arme, et
## les cases menacées. Règles pures sur l'état du combat.
class_name OpportunityAttacks
extends RefCounted


## Arme de son attaque d'opportunité : la première arme de corps à corps en
## main avec laquelle il peut frapper sans rien sortir (une réaction ne fait
## pas partie de l'action Attaque), sinon la frappe à mains nues.
##
## Un monstre pourrait frapper à mains nues, mais son IA ne le fait jamais
## (décision du commanditaire : il cherche à tuer). Sans arme de corps à
## corps en main, il ne menace donc personne : `null`, pas de fenêtre de
## réaction ouverte pour rien, pas de zone de menace.
static func opportunity_weapon(state: CombatState, combatant: Combatant) -> WeaponDef:
	for weapon in opportunity_weapons(state, combatant):
		if not weapon.is_unarmed() or not combatant.definition.monster:
			return weapon
	return null


## Ce qu'il peut utiliser pour une attaque d'opportunité (« one melee attack
## with a weapon or an Unarmed Strike ») : ses armes de corps à corps en
## main ou naturelles, puis la frappe à mains nues.
static func opportunity_weapons(state: CombatState, combatant: Combatant) -> Array[WeaponDef]:
	var found: Array[WeaponDef] = []
	for weapon in combatant.melee_weapons():
		if (
			(combatant.held.has(weapon) or weapon.natural)
			and Hands.for_attack(state, combatant, weapon, Targeting.AttackKind.MELEE, false).is_possible()
		):
			found.append(weapon)
	found.append(WeaponDef.unarmed_strike())
	return found


## Ennemis qui auraient droit à une attaque d'opportunité si `mover`
## suivait ce chemin, dans l'ordre où ils seraient sollicités. Sert aux
## prévisualisations et à l'IA : chacun peut encore décider de ne pas réagir.
static func opportunity_attackers(state: CombatState, mover: Combatant, path: Array[Vector2i]) -> Array[Combatant]:
	var found: Array[Combatant] = []
	var from := mover.cell
	for cell in path:
		var reactor := opportunity_reactor(state, mover, from, cell, found)
		while reactor != null:
			found.append(reactor)
			reactor = opportunity_reactor(state, mover, from, cell, found)
		from = cell
	return found


## Premier ennemi qui peut faire une attaque d'opportunité si `mover` va de
## `from` à `next` (SRD « Opportunity Attacks ») : il le voit, il a encore
## sa réaction, et ce pas fait sortir `mover` de son allonge. Aucun si
## `mover` s'est désengagé. Une créature que `mover` agrippe le suit : il ne
## quitte pas son allonge.
static func opportunity_reactor(
	state: CombatState, mover: Combatant, from: Vector2i, next: Vector2i, skip: Array[Combatant]
) -> Combatant:
	var dragged := Grappling.grappled_by(state, mover)
	for other in _opportunity_attackers_of(state, mover):
		# Charmé par celui qui s'éloigne, il ne peut pas l'attaquer.
		if skip.has(other) or dragged.has(other) or Conditions.is_charmed_by(state, other, mover):
			continue
		var weapon := opportunity_weapon(state, other)
		if _threatens(state, other, weapon, from) and not Targeting.is_cell_within_reach(other, next, weapon):
			return other
	return null


## Ennemis qui pourraient faire une attaque d'opportunité contre `mover` :
## ni inconscients ni neutralisés, réaction disponible, une arme de corps à corps en main, pas
## électrocutés (Poigne électrique), et `mover` n'est ni caché d'eux ni
## désengagé.
static func _opportunity_attackers_of(state: CombatState, mover: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	if Effects.has_effect(state, mover, Effect.DISENGAGED):
		return found
	for other in state.combatants:
		if other.side == mover.side or Conditions.is_incapacitated(state, other) or not other.reaction_available:
			continue
		if opportunity_weapon(state, other) == null or Stealth.is_hidden_from(state, mover, other):
			continue
		if Effects.has_effect(state, other, Effect.SHOCKED):
			continue
		found.append(other)
	return found


## `cell` est-elle dans l'allonge de `other`, et la voit-il ?
static func _threatens(state: CombatState, other: Combatant, weapon: WeaponDef, cell: Vector2i) -> bool:
	return Targeting.is_cell_within_reach(other, cell, weapon) and state.line_of_sight.is_clear(other.cell, cell)


## Zones de menace : pour chaque case que `mover` ne pourrait pas quitter
## sans risquer une attaque d'opportunité, les ennemis qui la menacent. Mêmes
## conditions que `opportunity_reactor` ; le décor n'y figure pas.
static func threat_cells(state: CombatState, mover: Combatant) -> Dictionary[Vector2i, Array]:
	var threats: Dictionary[Vector2i, Array] = {}
	for other in _opportunity_attackers_of(state, mover):
		var weapon := opportunity_weapon(state, other)
		var reach := Targeting.reach_squares(weapon)
		for dx in range(-reach, reach + 1):
			for dy in range(-reach, reach + 1):
				var cell := other.cell + Vector2i(dx, dy)
				if cell == other.cell or not state.pathfinder.is_inside(cell) or state.pathfinder.is_blocked(cell):
					continue
				if not _threatens(state, other, weapon, cell):
					continue
				if not threats.has(cell):
					threats[cell] = []
				threats[cell].append(other)
	return threats
