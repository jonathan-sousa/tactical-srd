## Mesure la difficulté des rencontres de Freeport : chaque combat joué
## `--n` fois par l'IA des deux camps (CombatSimulator, graines 1 à n),
## avec les prétirés du niveau où le récit les y mène, PV pleins. Puis la
## partie III enchaînée sans repos, comme dans le récit : PV et ressources
## passent d'un combat au suivant (ceux d'avant pour qui est resté à terre).
##
##     godot --headless --path . -s scripts/balance.gd -- --n=200
##
## L'IA joue le groupe moins bien qu'un joueur attentif : les chiffres
## comparent les rencontres entre elles, ils ne prédisent pas une partie.
extends SceneTree

const LEVEL_1: Array[StringName] = [&"thorgrim_lvl1", &"rollo_lvl1", &"alaina_lvl1", &"malevir_lvl1"]
const LEVEL_2: Array[StringName] = [&"thorgrim_lvl2", &"rollo_lvl2", &"alaina_lvl2", &"malevir_lvl2"]
## Les rencontres du récit, dans l'ordre, et le niveau du groupe.
const ENCOUNTERS: Dictionary[StringName, int] = {
	&"press_gang": 1,
	&"yellow_shields": 1,
	&"serpent_crossroads": 2,
	&"serpent_ambush": 2,
	&"skeleton_treasury": 2,
	&"serpent_temple": 2,
}
## La partie III : l'une des deux rencontres du carrefour, puis la suite.
const CHAIN_AFTER_CROSSROADS: Array[StringName] = [&"skeleton_treasury", &"serpent_temple"]

var _registry: DataRegistry


func _initialize() -> void:
	var n := 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--n=") and arg.trim_prefix("--n=").is_valid_int():
			n = arg.trim_prefix("--n=").to_int()
	_registry = DataRegistry.load_from()
	print("Combats isolés, PV pleins (%d graines) :" % n)
	for id in ENCOUNTERS:
		_print_single(id, _party(LEVEL_1 if ENCOUNTERS[id] == 1 else LEVEL_2), n)
	for crossroads: StringName in [&"serpent_crossroads", &"serpent_ambush"]:
		var chain: Array[StringName] = [crossroads]
		chain.append_array(CHAIN_AFTER_CROSSROADS)
		print("Partie III enchaînée, sans repos (%d graines) :" % n)
		_print_chain(chain, _party(LEVEL_2), n)
	quit()


func _party(ids: Array[StringName]) -> Array[CharacterDef]:
	var definitions: Array[CharacterDef] = []
	for id in ids:
		definitions.append(_registry.character(id))
	return definitions


func _print_single(id: StringName, party: Array[CharacterDef], n: int) -> void:
	var wins := 0
	var rounds := 0
	var hp_left := 0.0
	var downs := 0
	var deaths := 0
	var unfinished := 0
	for seed_value in range(1, n + 1):
		var sim := _play(CombatState.create_party(_registry.encounter(id), party), Dice.seeded(seed_value))
		if not sim.state.over:
			unfinished += 1
		elif sim.state.winner == Combatant.Side.PLAYER:
			wins += 1
		rounds += sim.state.round
		hp_left += _hp_ratio(sim.state)
		for event in sim.events:
			if (
				event is CombatantDownedEvent
				and (event as CombatantDownedEvent).combatant.side == Combatant.Side.PLAYER
			):
				downs += 1
		for member in sim.state.party():
			if member.dead:
				deaths += 1
	print(
		(
			"  %-20s victoires %5.1f %%  rounds %4.1f  PV restants %3.0f %%  chutes %4.2f  morts %4.2f  inachevés %d"
			% [
				id,
				100.0 * wins / n,
				float(rounds) / n,
				100.0 * hp_left / n,
				float(downs) / n,
				float(deaths) / n,
				unfinished
			]
		)
	)


func _print_chain(chain: Array[StringName], party: Array[CharacterDef], n: int) -> void:
	var reached: Array[int] = []
	var won: Array[int] = []
	var hp_before: Array[float] = []
	for id in chain:
		reached.append(0)
		won.append(0)
		hp_before.append(0.0)
	for seed_value in range(1, n + 1):
		var dice := Dice.seeded(seed_value)
		var members: Array[PartyMember] = []
		for definition in party:
			members.append(PartyMember.fresh(definition))
		for i in chain.size():
			reached[i] += 1
			var state := CombatState.create_party(_registry.encounter(chain[i]), party, members)
			hp_before[i] += _hp_ratio(state)
			var sim := _play(state, dice)
			if not sim.state.over or sim.state.winner != Combatant.Side.PLAYER:
				break
			won[i] += 1
			# Comme le récit (StoryRun.finish_combat) : un survivant debout garde ses
			# PV et ses ressources ; un personnage resté à terre, ceux d'avant.
			var next: Array[PartyMember] = []
			for member in state.party():
				var before := members[next.size()]
				next.append(PartyMember.after_combat(before, member) if member.hp > 0 else before)
			members = next
	for i in chain.size():
		print(
			(
				"  %-20s atteint %3d  gagné %5.1f %%  PV au départ %3.0f %%"
				% [
					chain[i],
					reached[i],
					100.0 * won[i] / maxi(reached[i], 1),
					100.0 * hp_before[i] / maxi(reached[i], 1)
				]
			)
		)


func _play(state: CombatState, dice: Dice) -> CombatSimulator:
	var sim := CombatSimulator.new(state, dice)
	sim.start()
	while not sim.is_finished():
		sim.step()
	return sim


## PV du groupe, sur leur maximum.
func _hp_ratio(state: CombatState) -> float:
	var hp := 0
	var max_hp := 0
	for member in state.party():
		hp += maxi(member.hp, 0)
		max_hp += member.definition.max_hp
	return float(hp) / max_hp
