## Actions préparées (SRD « Ready ») : préparer, retrouver le plan d'un
## combattant, l'annuler, et repérer le déclencheur qui vient de se
## produire. Règles pures sur l'état du combat.
class_name Ready
extends RefCounted


## Prépare une action (ReadyAction) : effet Préparé jusqu'au début de son
## prochain tour. Les ennemis qui remplissent déjà le déclencheur ne le
## déclencheront pas : il faut qu'un ennemi le remplisse sans le remplir
## avant.
static func ready(state: CombatState, plan: ReadiedPlan) -> Array[CombatEvent]:
	Effects.add_effect(
		state, Effect.new(Effect.READIED, plan.combatant, plan.combatant, Effect.Expiry.START_OF_SOURCE_TURN)
	)
	plan.seen = _ready_targets(state, plan)
	state.readied_plans[plan.combatant] = plan
	return [ActionReadiedEvent.new(plan)]


## Action préparée de ce combattant, ou `null` (aucune, ou plus valable).
static func readied_plan(state: CombatState, combatant: Combatant) -> ReadiedPlan:
	if not Effects.has_effect(state, combatant, Effect.READIED):
		return null
	return state.readied_plans.get(combatant)


## L'action préparée est jouée : elle n'est plus prête, ni la
## Concentration qui gardait son sort (pas celle d'un autre sort, comme
## Bénédiction).
static func clear_readied(state: CombatState, combatant: Combatant) -> void:
	Effects.remove_effect(state, combatant, Effect.READIED)
	var concentrating := Effects.effect_on(state, combatant, Effect.CONCENTRATING)
	if concentrating != null and concentrating.spell == null:
		Effects.remove_effect(state, combatant, Effect.CONCENTRATING)
	state.readied_plans.erase(combatant)


static func open_ready_window(
	state: CombatState, readier: Combatant, enemy: Combatant, move: ReactionWindow
) -> Array[CombatEvent]:
	var plan := state.readied_plans[readier]
	state.pending = ReadyWindow.new(readier, enemy, plan, move)
	return [ReadyTriggerOccurredEvent.new(readier, enemy, plan)]


## Premier déclencheur d'action préparée qui vient de se produire, ou `null`
## s'il n'y en a pas. Met à jour ce que chaque combattant prêt voyait. Rien
## pendant son propre tour, ni s'il est neutralisé ou a déjà pris sa
## réaction.
static func next_ready_trigger(state: CombatState) -> ReadyTrigger:
	if state.pending != null or state.over:
		return null
	for readier in state.combatants:
		var plan := readied_plan(state, readier)
		if plan == null:
			continue
		var current := _ready_targets(state, plan)
		var fresh: Array[Combatant] = []
		for enemy in current:
			if not plan.seen.has(enemy):
				fresh.append(enemy)
		plan.seen = current
		if fresh.is_empty() or readier == state.active() or not readier.reaction_available:
			continue
		# Neutralisé (à terre, paralysé, renvoyé…), on ne prend pas de réaction.
		if Conditions.is_incapacitated(state, readier):
			continue
		return ReadyTrigger.new(readier, fresh[0])
	return null


## Ennemis qui remplissent le déclencheur de `plan` en ce moment : vus du
## combattant prêt, et au contact (ADJACENT), à portée de son arme ou de
## son sort (IN_RANGE), ou simplement vus (APPEARS). Charmé, il ne vise
## pas son charmeur.
static func _ready_targets(state: CombatState, plan: ReadiedPlan) -> Array[Combatant]:
	var readier := plan.combatant
	var found: Array[Combatant] = []
	for enemy in state.living_enemies_of(readier):
		if not Targeting.can_see(state, readier, enemy) or Conditions.is_charmed_by(state, readier, enemy):
			continue
		match plan.trigger:
			ReadyAction.ADJACENT:
				if GridPathfinder.chebyshev(readier.cell, enemy.cell) > 1:
					continue
			ReadyAction.IN_RANGE:
				if Targeting.attack_kind_at(readier, enemy.cell, plan.range_weapon()) == Targeting.AttackKind.NONE:
					continue
		found.append(enemy)
	return found
