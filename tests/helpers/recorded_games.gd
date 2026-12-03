## Parties enregistrées pour les tests : le joueur est joué par l'IA, et
## chacun de ses choix est noté dans un CombatRecord, comme le fait la scène
## de combat pour un vrai joueur.
extends RefCounted


## Combat de l'histoire (vraies données) joué jusqu'au bout avec cette
## graine ; renvoie son enregistrement, résultat compris. Sans `members`, le
## Guerrier seul et frais ; sinon, le groupe dans cette situation.
static func record(
	seed_value: int, encounter_id: StringName = &"goblin_ambush", members: Array[PartyMember] = []
) -> CombatRecord:
	var registry := DataRegistry.load_from()
	var definitions: Array[CharacterDef] = [registry.character(&"fighter_lvl1")]
	if not members.is_empty():
		definitions.clear()
		for member in members:
			definitions.append(registry.character(member.id))
	var state := CombatState.create_party(registry.encounter(encounter_id), definitions, members)
	var dice := Dice.seeded(seed_value)
	var recorded := CombatRecord.new()
	recorded.seed_value = seed_value
	recorded.encounter_id = encounter_id
	for member in state.party():
		recorded.party.append(PartyMember.of(member))
	state.start(dice)
	# Alert : l'échange d'initiative se décide avant le premier tour.
	while state.pending != null:
		_play(state, dice, EnemyAI.decide(state), recorded)
	var steps := 0
	while not state.is_over and steps < CombatSimulator.MAX_ACTIONS:
		_play(state, dice, EnemyAI.next_action(state, state.active()), recorded)
		while state.pending != null and not state.is_over:
			_play(state, dice, EnemyAI.decide(state), recorded)
		steps += 1
	recorded.outcome = CombatRecord.outcome_of(state)
	return recorded


## Rejoue un enregistrement : les choix du joueur sont lus dans le fichier,
## l'IA joue le reste. Renvoie l'état final, ou `null` si un choix ne
## correspond plus.
static func replay(recorded: CombatRecord) -> CombatState:
	var registry := DataRegistry.load_from()
	var definitions: Array[CharacterDef] = []
	for member in recorded.party:
		definitions.append(registry.character(member.id))
	var state := CombatState.create_party(registry.encounter(recorded.encounter_id), definitions, recorded.party)
	var dice := Dice.seeded(recorded.seed_value)
	state.start(dice)
	var index := 0
	var steps := 0
	while not state.is_over and steps < CombatSimulator.MAX_ACTIONS:
		var deciding := state.pending.decider if state.pending != null else state.active()
		var action: Action
		if deciding.side == Combatant.Side.PLAYER:
			if index >= recorded.entries.size():
				return null
			action = CombatRecord.decode(recorded.entries[index], deciding, state)
			index += 1
		elif state.pending != null:
			action = EnemyAI.decide(state)
		else:
			action = EnemyAI.next_action(state, deciding)
		if action == null or not action.validate(state).is_empty():
			return null
		action.execute(state, dice)
		steps += 1
	return state


static func _play(state: CombatState, dice: Dice, action: Action, recorded: CombatRecord) -> void:
	if action.actor.side == Combatant.Side.PLAYER:
		recorded.entries.append(CombatRecord.encode(action))
	action.execute(state, dice)
