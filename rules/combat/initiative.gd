## Ordre d'initiative : d20 + bonus d'initiative de la fiche, du plus haut au
## plus bas, avec l'avantage (caché, donc Invisible) ou le désavantage
## (surpris) de certains combattants. Le tirage (`roll`) ouvre le combat :
## égalités, capacités d'initiative (Alert), puis le premier tour.
##
## Égalité (SRD « Ties ») : entre un monstre et un personnage, le MJ décide,
## et le jeu fait passer le personnage d'abord (docs/rules-deviations.md,
## décisions de MJ) ; entre personnages, le joueur choisit ensuite (voir
## InitiativeTieWindow) ; sinon, l'ordre de la liste fournie.
class_name Initiative
extends RefCounted


## Tire l'initiative, un test d20 par combattant dans l'ordre de la liste,
## puis classe les jets. Un combattant caché a l'avantage ; un adversaire
## dont il est caché est surpris et a le désavantage (SRD « Surprise »).
static func roll(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	state.initiative_tests.clear()
	for combatant in state.combatants:
		var mode := Dice.RollMode.NORMAL
		if Stealth.is_hidden(state, combatant):
			mode = Dice.RollMode.ADVANTAGE
		elif not Stealth.hidden_enemies_of(state, combatant).is_empty():
			mode = Dice.RollMode.DISADVANTAGE
		var test := D20Test.new(
			combatant, D20Test.Kind.INITIATIVE, D20Test.INITIATIVE, mode, combatant.definition.initiative_bonus, 0
		)
		test.roll = dice.roll_d20(mode)
		state.initiative_tests.append(test)
	return _next_test(state, 0, dice)


## L'ordre d'initiative est fixé : on l'annonce. Juste après, les capacités
## peuvent ouvrir une décision (Alert : échange avec un allié).
static func after_ties(state: CombatState) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = [InitiativeRolledEvent.new(state.initiative)]
	events.append_array(next_decision(state))
	return events


## Décision suivante d'une capacité d'initiative (Alert), dans l'ordre
## d'initiative : chaque combattant n'est interrogé qu'une fois, et le
## premier tour attend toutes les réponses. Plus rien à demander : le
## premier tour commence.
static func next_decision(state: CombatState) -> Array[CombatEvent]:
	for entry in state.initiative:
		var owner := entry.combatant
		if state.initiative_asked.has(owner):
			continue
		state.initiative_asked.append(owner)
		var decision := Features.initiative_decision(state, owner)
		if decision != null:
			state.pending = decision
			return []
	state.initiative_asked.clear()
	return state.begin_first_turn()


## Égalité d'initiative tranchée par le joueur : `first` passe devant les
## autres personnages de `tied`, qui gardent leur ordre.
static func put_first_among(state: CombatState, first: Combatant, tied: Array[Combatant]) -> void:
	var slots: Array[int] = []
	var tied_entries: Array[InitiativeEntry] = []
	for i in state.initiative.size():
		if tied.has(state.initiative[i].combatant):
			slots.append(i)
			tied_entries.append(state.initiative[i])
	var ordered: Array[InitiativeEntry] = []
	for entry in tied_entries:
		if entry.combatant == first:
			ordered.append(entry)
	for entry in tied_entries:
		if entry.combatant != first:
			ordered.append(entry)
	for k in slots.size():
		state.initiative[slots[k]] = ordered[k]


## Classe des jets d'initiative : du plus haut total au plus bas.
static func sort(entries: Array[InitiativeEntry]) -> Array[InitiativeEntry]:
	entries = entries.duplicate()
	# sort_custom n'est pas un tri stable : on garde la position d'origine
	# pour départager deux combattants du même camp à égalité.
	var original_index: Dictionary[InitiativeEntry, int] = {}
	for i in entries.size():
		original_index[entries[i]] = i

	entries.sort_custom(
		func(a: InitiativeEntry, b: InitiativeEntry) -> bool:
			if a.total() != b.total():
				return a.total() > b.total()
			var a_is_player := a.combatant.side == Combatant.Side.PLAYER
			var b_is_player := b.combatant.side == Combatant.Side.PLAYER
			if a_is_player != b_is_player:
				return a_is_player
			return original_index[a] < original_index[b]
	)
	return entries


# Chaque jet d'initiative peut attendre une décision (Chance du Halfelin,
# Inspiration héroïque) : on les reprend un par un, puis on classe.
static func _next_test(state: CombatState, index: int, dice: Dice) -> Array[CombatEvent]:
	if index >= state.initiative_tests.size():
		return _order(state)
	var test := state.initiative_tests[index]
	test.finish = func(_rolled: D20Test, next_dice: Dice) -> Array[CombatEvent]:
		return _next_test(state, index + 1, next_dice)
	return D20Tests.resume(state, test, dice)


static func _order(state: CombatState) -> Array[CombatEvent]:
	var entries: Array[InitiativeEntry] = []
	for test in state.initiative_tests:
		entries.append(InitiativeEntry.new(test.combatant, test.roll, test.bonus))
	# Chaque test garde une fonction de suite qui pointe vers l'état : on les
	# lâche, sinon l'état et ses tests se retiendraient l'un l'autre (un cycle
	# de références que RefCounted ne libère jamais).
	state.initiative_tests.clear()
	state.set_initiative(sort(entries))
	# Égalité entre personnages : le joueur choisit l'ordre.
	var tie := InitiativeTieWindow.open(state)
	if tie != null:
		state.pending = tie
		return []
	return after_ties(state)
