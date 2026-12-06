## Comportements qu'un combat automatique doit pouvoir montrer, reconnus à
## partir des événements du moteur. Chaque scénario est une fonction qui
## reçoit le simulateur, une fois le combat terminé, et dit s'il s'est
## produit.
##
## L'attaque d'opportunité n'y figure pas : les deux IA évitent toujours d'en
## provoquer une (elles se désengagent d'abord). La règle est couverte par
## tests/rules/opportunity_attack_test.gd.
##
## Partagé par les combats de référence (tests/rules/reference_combats_test.gd)
## et l'outil qui cherche une graine pour chacun (scripts/find_seeds.gd).
extends RefCounted


static func all() -> Dictionary[StringName, Callable]:
	return {
		&"embuscade_tir_cache": _has_ambush_shot,
		&"desengagement_nimble_escape": _has_nimble_disengage,
		&"second_souffle": _has_second_wind,
		&"inspiration_heroique": _has_inspiration,
		&"graze": _has_graze,
		&"chercher_trouve": _search_finds,
		&"releve_sur_20": _has_revival,
		&"stabilise": _has_stabilization,
		&"guerrier_meurt": _fighter_dies,
		&"victoire": _is_victory,
	}


## Le Gobelin caché tire avec l'avantage et se révèle.
static func _has_ambush_shot(sim: CombatSimulator) -> bool:
	for event in sim.events:
		if event is AttackRolledEvent:
			var advantage := (event as AttackRolledEvent).result.advantage
			if advantage != null and advantage.advantages.has(AdvantageResolver.ATTACKER_HIDDEN):
				return true
	return false


static func _has_nimble_disengage(sim: CombatSimulator) -> bool:
	for event in sim.events:
		if event is ActionTakenEvent:
			var taken := event as ActionTakenEvent
			if taken.bonus_action_feature != null and taken.action == StandardAction.DISENGAGE:
				return true
	return false


static func _has_second_wind(sim: CombatSimulator) -> bool:
	return _has(sim, CombatantHealedEvent)


static func _has_inspiration(sim: CombatSimulator) -> bool:
	return _has(sim, InspirationUsedEvent)


static func _has_graze(sim: CombatSimulator) -> bool:
	for event in sim.events:
		if event is DamageDealtEvent and (event as DamageDealtEvent).graze:
			return true
	return false


static func _search_finds(sim: CombatSimulator) -> bool:
	for event in sim.events:
		if event is SearchAttemptedEvent and not (event as SearchAttemptedEvent).found.is_empty():
			return true
	return false


static func _has_revival(sim: CombatSimulator) -> bool:
	for event in sim.events:
		if event is DeathSaveRolledEvent and (event as DeathSaveRolledEvent).revived:
			return true
	return false


static func _has_stabilization(sim: CombatSimulator) -> bool:
	return _has(sim, CombatantStabilizedEvent)


static func _fighter_dies(sim: CombatSimulator) -> bool:
	return sim.state.combatants[0].dead


static func _is_victory(sim: CombatSimulator) -> bool:
	return sim.state.over and sim.state.winner == Combatant.Side.PLAYER


static func _has(sim: CombatSimulator, script: Script) -> bool:
	for event in sim.events:
		if event.get_script() == script:
			return true
	return false


## Combat de l'histoire (vraies données), joué jusqu'au bout avec cette graine.
static func play(seed_value: int) -> CombatSimulator:
	var registry := DataRegistry.load_from()
	var fighter: Array[CharacterDef] = [registry.character(&"fighter_lvl1")]
	var state := CombatState.create_party(registry.encounter(&"goblin_ambush"), fighter)
	var sim := CombatSimulator.new(state, Dice.seeded(seed_value))
	sim.start()
	while not sim.is_finished():
		sim.step()
	return sim
