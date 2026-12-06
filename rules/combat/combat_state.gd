## État complet d'un combat : grille, combattants, initiative, tour en cours.
##
## Ne contient aucune référence à un Node : il pourra être sérialisé plus
## tard (état initial + liste des actions jouées) pour sauvegarder en combat.
## On ne le modifie qu'à travers les actions (rules/actions/).
class_name CombatState
extends RefCounted

## Quand proposer l'Inspiration héroïque (réglage du joueur) : après un
## échec (attaque ratée, test raté, jet contre la mort raté), après chaque
## dé (d20 et dégâts), ou jamais.
enum InspirationOffer { ON_FAILURE, ON_EVERY_DIE, NEVER }

## Pas de case (Pousser sans place où repousser…).
const NO_CELL := Vector2i(-1, -1)

var encounter: EncounterDef
var pathfinder: GridPathfinder
var line_of_sight: LineOfSight
## Ordre de création : les personnages joueurs dans l'ordre du groupe, puis
## les ennemis de la rencontre.
var combatants: Array[Combatant] = []
var initiative: Array[InitiativeEntry] = []
## Effets temporaires en cours sur les combattants (voir Effect).
var effects: Array[Effect] = []
## Types de monstres connus du groupe (action Étudier), par id de fiche :
## leurs PV exacts, attaques et capacités s'affichent.
var known_monsters: Array[StringName] = []
## Influencer : les façons (compétences) qui ont échoué sur chaque ennemi
## pendant ce combat.
var influence_attempts: Dictionary[Combatant, Array] = {}

var round: int = 0
## Nombre de tours commencés depuis le début du combat, tous combattants
## confondus. Sert aux règles « une fois par tour ».
var turn_count: int = 0
## Déplacement restant du combattant actif, en cases.
var movement_left: int = 0
## Action du tour déjà utilisée ?
var action_used: bool = false
## Action bonus du tour déjà utilisée ?
var bonus_action_used: bool = false
## Arme Légère de l'action Attaque de ce tour, ou `null` : elle ouvre
## l'attaque de la main libre en action bonus (propriété Light).
var light_attack_weapon: WeaponDef = null
## Cette arme Légère a-t-elle été lancée (elle a donc quitté la main) ?
var light_attack_thrown: bool = false
## Interaction gratuite avec un objet déjà faite ce tour-ci (SRD
## « Interacting with Things »).
var object_interaction_used: bool = false
## Armes au sol : lancées, ou lâchées par un combattant inconscient.
var ground: Array[GroundItem] = []
## Objets d'un personnage du groupe tenus par un autre combattant, dans
## l'ordre où ils ont été ramassés.
var borrowed: Array[BorrowedItem] = []

## Décision en attente (réaction, relance…), ou `null`. Tant qu'elle est
## ouverte, seule une réponse est possible (voir PendingDecision).
var pending: PendingDecision = null
## Actions préparées, par combattant (valables tant qu'il a l'effet
## Effect.READIED).
var readied_plans: Dictionary[Combatant, ReadiedPlan] = {}
## Déplacements suspendus par une action préparée, à reprendre dès que plus
## rien n'attend (voir `after_action`) ; le dernier d'abord.
var suspended_moves: Array[ReactionWindow] = []
## Quand proposer l'Inspiration héroïque (voir InspirationOffer).
var inspiration_offer := InspirationOffer.ON_FAILURE

var over: bool = false
## Plus d'ennemi debout, mais des personnages encore mourants : le combat
## continue le temps de les stabiliser (voir `check_end`).
var aftermath: bool = false
## Dés de l'action en cours (voir Action.execute), pour la fin du combat.
var current_dice: Dice
## Camp vainqueur, valable seulement quand `over` est vrai.
var winner: Combatant.Side = Combatant.Side.PLAYER

# Tests d'initiative du début du combat, un par combattant, dans l'ordre de
# la liste : ils peuvent attendre une décision (Chance du Halfelin).
var _initiative_tests: Array[D20Test] = []
## Combattants déjà interrogés par une capacité d'initiative (Alert) avant le
## premier tour : chacun ne l'est qu'une fois.
var _initiative_asked: Array[Combatant] = []

var _active_index: int = -1


## Combat d'un seul personnage joueur. `player_hp` : ses PV au début du
## combat (ceux qui lui restent dans l'histoire). Par défaut, ses PV maximum.
static func create(p_encounter: EncounterDef, player: CharacterDef, player_hp: int = -1) -> CombatState:
	var definitions: Array[CharacterDef] = [player]
	var state := create_party(p_encounter, definitions)
	if player_hp >= 0:
		state.combatants[0].hp = mini(player_hp, player.max_hp)
	return state


## Combat d'un groupe : chaque personnage part de la case de départ de même
## rang dans la rencontre, avec les PV et ressources de sa fiche, ou ceux de
## `members` (même ordre) quand il les a dépensés plus tôt dans l'histoire.
##
## `known` : types de monstres déjà étudiés plus tôt dans l'histoire.
static func create_party(
	p_encounter: EncounterDef,
	definitions: Array[CharacterDef],
	members: Array[PartyMember] = [],
	known: Array[StringName] = []
) -> CombatState:
	assert(
		definitions.size() <= p_encounter.player_starts.size(),
		"Rencontre « %s » : pas assez de cases de départ pour le groupe." % p_encounter.id
	)
	var state := CombatState.new()
	state.encounter = p_encounter
	state.known_monsters.assign(known)
	# Un muret bloque le passage comme un obstacle, mais pas la vue.
	state.pathfinder = GridPathfinder.new(
		p_encounter.grid_size, p_encounter.blocked_cells + p_encounter.low_walls, p_encounter.difficult_cells
	)
	state.line_of_sight = LineOfSight.new(p_encounter.blocked_cells)
	for i in definitions.size():
		var member := Combatant.new(definitions[i], Combatant.Side.PLAYER, p_encounter.player_starts[i])
		if i < members.size():
			members[i].apply_to(member)
		state.combatants.append(member)
	for placement in p_encounter.enemies:
		var enemy := Combatant.new(placement.character, Combatant.Side.ENEMY, placement.cell)
		if not placement.held.is_empty():
			enemy.held.clear()
			for weapon in placement.held:
				var own := placement.character.weapon_by_id(weapon.id)
				if own != null:
					enemy.held.append(own)
		state.combatants.append(enemy)
	state._number_namesakes()
	return state


# Plusieurs combattants de même fiche : on les numérote dans l'ordre de la
# rencontre, pour les distinguer dans le journal et sur le plateau.
func _number_namesakes() -> void:
	var counts: Dictionary[StringName, int] = {}
	for combatant in combatants:
		counts[combatant.definition.id] = counts.get(combatant.definition.id, 0) + 1
	var seen: Dictionary[StringName, int] = {}
	for combatant in combatants:
		var id := combatant.definition.id
		if counts[id] > 1:
			seen[id] = seen.get(id, 0) + 1
			combatant.number = seen[id]
			combatant.display_name = "%s %d" % [combatant.definition.display_name, combatant.number]


## Personnages joueurs, morts compris, dans l'ordre du groupe.
func party() -> Array[Combatant]:
	var members: Array[Combatant] = []
	for combatant in combatants:
		if combatant.side == Combatant.Side.PLAYER:
			members.append(combatant)
	return members


## Tire l'initiative et commence le premier tour.
##
## Embuscade : avant l'initiative, chaque ennemi hors de vue tente de se
## cacher. Un combattant caché a l'avantage à l'initiative (condition
## Invisible) ; un adversaire dont il est caché est surpris et a le
## désavantage (SRD « Surprise »).
func start(dice: Dice) -> Array[CombatEvent]:
	current_dice = dice
	var events: Array[CombatEvent] = []
	if encounter.ambush:
		for combatant in combatants:
			if combatant.side == Combatant.Side.ENEMY and Stealth.can_hide(self, combatant):
				events.append_array(Stealth.roll_hide(self, combatant, dice, null))

	_initiative_tests.clear()
	for combatant in combatants:
		var mode := Dice.RollMode.NORMAL
		if Stealth.is_hidden(self, combatant):
			mode = Dice.RollMode.ADVANTAGE
		elif not Stealth.hidden_enemies_of(self, combatant).is_empty():
			mode = Dice.RollMode.DISADVANTAGE
		var test := D20Test.new(
			combatant, D20Test.Kind.INITIATIVE, D20Test.INITIATIVE, mode, combatant.definition.initiative_bonus, 0
		)
		test.roll = dice.roll_d20(mode)
		_initiative_tests.append(test)
	events.append_array(_next_initiative_test(0, dice))
	return events


# Chaque jet d'initiative peut attendre une décision (Chance du Halfelin,
# Inspiration héroïque) : on les reprend un par un, puis on classe.
func _next_initiative_test(index: int, dice: Dice) -> Array[CombatEvent]:
	if index >= _initiative_tests.size():
		return _sort_initiative()
	var test := _initiative_tests[index]
	test.finish = func(_roll: D20Roll, next_dice: Dice) -> Array[CombatEvent]:
		return _next_initiative_test(index + 1, next_dice)
	return continue_test(test, dice)


func _sort_initiative() -> Array[CombatEvent]:
	var entries: Array[InitiativeEntry] = []
	for test in _initiative_tests:
		entries.append(InitiativeEntry.new(test.combatant, test.roll, test.bonus))
	# Chaque test garde une fonction de suite qui pointe vers cet état : on
	# les lâche, sinon l'état et ses tests se retiendraient l'un l'autre (un
	# cycle de références que RefCounted ne libère jamais).
	_initiative_tests.clear()
	initiative = Initiative.sort(entries)
	round = 1
	_active_index = 0
	turn_count = 1
	_reset_turn_budget()
	# Égalité entre personnages : le joueur choisit l'ordre.
	var tie := InitiativeTieWindow.open(self)
	if tie != null:
		pending = tie
		return []
	return after_initiative_ties()


## L'ordre d'initiative est fixé : on l'annonce. Juste après, les capacités
## peuvent ouvrir une décision (Alert : échange avec un allié).
func after_initiative_ties() -> Array[CombatEvent]:
	var events: Array[CombatEvent] = [InitiativeRolledEvent.new(initiative)]
	events.append_array(next_initiative_decision())
	return events


## Décision suivante d'une capacité d'initiative (Alert), dans l'ordre
## d'initiative : chaque combattant n'est interrogé qu'une fois, et le
## premier tour attend toutes les réponses. Plus rien à demander : le
## premier tour commence.
func next_initiative_decision() -> Array[CombatEvent]:
	for entry in initiative:
		var owner := entry.combatant
		if _initiative_asked.has(owner):
			continue
		_initiative_asked.append(owner)
		var decision := Features.initiative_decision(self, owner)
		if decision != null:
			pending = decision
			return []
	_initiative_asked.clear()
	return _begin_first_turn()


## Égalité d'initiative tranchée par le joueur : `first` passe devant les
## autres personnages de `tied`, qui gardent leur ordre.
func put_first_among(first: Combatant, tied: Array[Combatant]) -> void:
	var slots: Array[int] = []
	var tied_entries: Array[InitiativeEntry] = []
	for i in initiative.size():
		if tied.has(initiative[i].combatant):
			slots.append(i)
			tied_entries.append(initiative[i])
	var ordered: Array[InitiativeEntry] = []
	for entry in tied_entries:
		if entry.combatant == first:
			ordered.append(entry)
	for entry in tied_entries:
		if entry.combatant != first:
			ordered.append(entry)
	for k in slots.size():
		initiative[slots[k]] = ordered[k]


## Lance un test d20 et le joue jusqu'au bout, sauf si son lanceur peut
## encore changer le dé : la décision attend alors (voir D20Test).
func roll_test(test: D20Test, dice: Dice) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var assist := (
		Effects.assist_for(self, test.combatant, test.label) if test.kind == D20Test.Kind.ABILITY_CHECK else null
	)
	if assist != null:
		# Action Aider : avantage, qui annule un désavantage (armure lourde).
		effects.erase(assist)
		var disadvantage := 1 if test.mode == Dice.RollMode.DISADVANTAGE else 0
		test.mode = AdvantageResolver.combine(1, disadvantage)
		events.append(CheckAssistedEvent.new(test.combatant, assist.source, assist.skill))
	test.roll = dice.roll_d20(test.mode)
	events.append_array(continue_test(test, dice))
	return events


## Un combattant quitte le combat (il s'enfuit ou se rend, action
## Influencer) : il disparaît du plateau et de l'initiative, avec ses effets
## et ceux qu'il a donnés (une prise cesse), et son déplacement interrompu.
## Si c'était son tour, l'initiative pointe sur celui d'avant (-1 pour le
## premier) : `pass_turn` donne alors le tour au suivant, dans le même round.
func remove_combatant(combatant: Combatant) -> void:
	for i in initiative.size():
		if initiative[i].combatant == combatant:
			if i <= _active_index:
				_active_index -= 1
			initiative.remove_at(i)
			break
	suspended_moves = suspended_moves.filter(func(move: ReactionWindow) -> bool: return move.mover != combatant)
	combatants.erase(combatant)
	for effect: Effect in effects.duplicate():
		if effect.target == combatant or effect.source == combatant:
			effects.erase(effect)
	readied_plans.erase(combatant)
	influence_attempts.erase(combatant)


## Reprend un test d20 : décision d'une capacité (Chance du Halfelin sur
## un 1, voir Features.d20_decision), puis Inspiration
## héroïque selon le réglage (InspirationOffer), puis la suite du test.
func continue_test(test: D20Test, dice: Dice) -> Array[CombatEvent]:
	var decision := Features.d20_decision(self, test)
	if decision != null:
		pending = decision
		return []
	if (
		not test.inspiration_used
		and test.combatant.uses_left(Feature.HEROIC_INSPIRATION) > 0
		and _offers_inspiration(not test.is_success())
	):
		pending = InspirationWindow.for_test(test)
		return []
	return test.finish.call(test.roll, dice)


## Propose-t-on l'Inspiration héroïque après ce jet ?
func _offers_inspiration(failed: bool) -> bool:
	match inspiration_offer:
		InspirationOffer.ON_FAILURE:
			return failed
		InspirationOffer.ON_EVERY_DIE:
			return true
	return false


## Propose-t-on de relancer un dé de dégâts (Inspiration héroïque, réglage
## « après chaque dé ») ?
func offers_damage_inspiration(attacker: Combatant) -> bool:
	return attacker.uses_left(Feature.HEROIC_INSPIRATION) > 0 and inspiration_offer == InspirationOffer.ON_EVERY_DIE


## Premier tour du combat, une fois l'ordre d'initiative fixé.
func _begin_first_turn() -> Array[CombatEvent]:
	_reset_turn_budget()
	return [TurnStartedEvent.new(active(), round)]


## Rang d'un combattant dans l'ordre d'initiative (0 : le premier), -1
## s'il n'y figure pas.
func initiative_rank(combatant: Combatant) -> int:
	for i in initiative.size():
		if initiative[i].combatant == combatant:
			return i
	return -1


## Combattant dont c'est le tour.
func active() -> Combatant:
	if _active_index < 0:
		return null
	return initiative[_active_index].combatant


## Combattant vivant sur cette case (même inconscient ou caché), ou `null`.
## Un mort ne compte plus : sa case est libre.
func combatant_at(cell: Vector2i) -> Combatant:
	for combatant in combatants:
		if not combatant.dead and combatant.cell == cell:
			return combatant
	return null


## Ennemis debout au contact de `combatant` (à 5 ft) qui le voient.
func enemies_next_to(combatant: Combatant) -> Array[Combatant]:
	var enemies: Array[Combatant] = []
	for enemy in living_enemies_of(combatant):
		if GridPathfinder.chebyshev(enemy.cell, combatant.cell) <= 1 and Targeting.can_see(self, enemy, combatant):
			enemies.append(enemy)
	return enemies


## Ennemis vivants (debout, inconscients ou cachés) de `combatant`.
func living_enemies_of(combatant: Combatant) -> Array[Combatant]:
	var enemies: Array[Combatant] = []
	for other in combatants:
		if other.side != combatant.side and not other.dead:
			enemies.append(other)
	return enemies


## Le combattant dont c'était le tour a quitté le combat
## (`remove_combatant`) : sa fin de tour n'a plus d'objet, le tour passe
## directement au suivant.
func pass_turn(dice: Dice) -> Array[CombatEvent]:
	return _start_next_turn(dice)


## Passe au prochain combattant vivant ; nouveau round quand on revient au
## début de l'initiative. Un combattant mourant fait son jet contre la mort
## au début de son tour : il faut alors des dés.
func advance_turn(dice: Dice = null) -> Array[CombatEvent]:
	var events := Movement.squeezed(self, active())
	events.append_array(Effects.expire_effects(self, active(), Effect.Expiry.END_OF_SOURCE_TURN))
	# Ce qui dure jusqu'à la fin du prochain tour de ce combattant finira au
	# bout de celui-là.
	for effect in effects:
		if effect.source == active() and effect.expiry == Effect.Expiry.END_OF_SOURCE_NEXT_TURN:
			effect.expiry = Effect.Expiry.END_OF_SOURCE_TURN
	# Fin du tour : un caché resté en vue est trouvé.
	events.append_array(Stealth.reveal_exposed(self))
	events.append_array(_start_next_turn(dice))
	return events


## Début du tour du prochain combattant vivant de l'initiative.
func _start_next_turn(dice: Dice) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for i in initiative.size():
		_active_index += 1
		if _active_index >= initiative.size():
			_active_index = 0
			round += 1
		if not active().dead:
			break
	turn_count += 1
	_reset_turn_budget()
	# La réaction revient au début du tour de son propriétaire.
	active().reaction_available = true
	events.append(TurnStartedEvent.new(active(), round))
	events.append_array(Effects.expire_effects(self, active(), Effect.Expiry.START_OF_SOURCE_TURN))
	if active().is_dying():
		assert(dice != null, "Jet contre la mort : il faut des dés pour changer de tour.")
		events.append_array(HitPoints.roll_death_save(self, active(), dice))
	# Un combattant qui reprend connaissance voit les cachés en vue.
	events.append_array(Stealth.reveal_exposed(self, active()))
	return events


## Suite de chaque action, quand plus rien n'attend : les déplacements
## suspendus par une action préparée reprennent, puis le déclencheur d'une
## action préparée peut s'être produit (un ennemi sorti de sa cachette pour
## attaquer, un autre repoussé à portée…).
func after_action() -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	while pending == null and not over and not suspended_moves.is_empty():
		events.append_array(Movement.resume_movement(self, suspended_moves.pop_back()))
	if pending != null or over:
		return events
	var fired := Ready.next_ready_trigger(self)
	if fired != null:
		events.append_array(Ready.open_ready_window(self, fired.readier, fired.enemy, null))
	return events


## Jet de sauvegarde de `combatant` en Force ou en Dextérité contre `dc`,
## demandé par `source` (`reason` : Agripper, Pousser). `then` est la suite,
## selon la réussite : Callable(success: bool, dice: Dice) ->
## Array[CombatEvent]. C'est un test d20 : la Chance du Halfelin et
## l'Inspiration héroïque peuvent le suspendre. Inconscient, l'échec est
## automatique, sans jet.
func roll_saving_throw(
	combatant: Combatant,
	ability: Abilities.Ability,
	dc: int,
	reason: StringName,
	source: Combatant,
	then: Callable,
	dice: Dice,
) -> Array[CombatEvent]:
	assert(
		ability == Abilities.Ability.STRENGTH or ability == Abilities.Ability.DEXTERITY,
		"Jet de sauvegarde non prévu : %d" % ability
	)
	if SavingThrows.auto_fails(combatant, ability):
		var failed: Array[CombatEvent] = [
			SavingThrowRolledEvent.new(combatant, ability, null, 0, dc, false, reason, source)
		]
		failed.append_array(then.call(false, dice))
		return failed
	var bonus := SavingThrows.bonus(combatant, ability)
	var label := D20Test.STRENGTH_SAVE if ability == Abilities.Ability.STRENGTH else D20Test.DEXTERITY_SAVE
	var test := D20Test.new(
		combatant, D20Test.Kind.SAVING_THROW, label, SavingThrows.mode(self, combatant, ability), bonus, dc
	)
	test.finish = func(roll: D20Roll, next_dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= dc
		var event := SavingThrowRolledEvent.new(combatant, ability, roll, bonus, dc, success, reason, source)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		events.append_array(then.call(success, next_dice))
		return events
	return roll_test(test, dice)


## Lâche les décisions en suspens et les déplacements interrompus, quand le
## combat est abandonné (scène quittée en pleine question). Leurs fonctions
## de suite pointent vers cet état : sans cela, l'état et elles se
## retiendraient l'un l'autre, et RefCounted ne les libérerait jamais.
func release() -> void:
	pending = null
	suspended_moves.clear()
	_initiative_tests.clear()
	_initiative_asked.clear()
	borrowed.clear()


## Termine le combat si un camp n'a plus personne en lice. Un combattant
## mourant y est encore : ses jets contre la mort peuvent le relever. Un
## mort ou un stabilisé n'y est plus : sans allié pour le soigner, un
## stabilisé ne se relèvera pas pendant le combat.
##
## Après une victoire, les personnages restés à terre se relèvent à 1 PV
## (voir CombatantRecoveredEvent).
func check_end() -> Array[CombatEvent]:
	if over:
		return []
	# Un compagnon mort : l'aventure s'arrête (décision de MJ, voir
	# docs/rules-deviations.md).
	for member in party():
		if member.dead:
			return _end(Combatant.Side.ENEMY)
	var enemy_standing := false
	for combatant in combatants:
		if combatant.side == Combatant.Side.ENEMY and not combatant.is_down():
			enemy_standing = true
	var dying: Array[Combatant] = []
	var player_in_fight := false
	for member in party():
		if member.is_dying():
			dying.append(member)
		if not member.stable and not member.knocked_out:
			player_in_fight = true

	if enemy_standing:
		# Tous les personnages stabilisés ou assommés : défaite (décision de MJ).
		return [] if player_in_fight else _end(Combatant.Side.ENEMY)
	if not dying.is_empty():
		# Plus d'ennemi debout : on stabilise les mourants (Aider, Médecine),
		# pendant qu'ils font leurs jets contre la mort.
		if aftermath:
			return []
		aftermath = true
		return [AftermathStartedEvent.new(dying)]
	var events: Array[CombatEvent] = []
	Inventory.return_to_owners(self)
	# Un personnage stabilisé regagne 1 PV au bout de 1d4 heures.
	for member in party():
		if member.stable and member.hp <= 0:
			var hours := current_dice.roll_die(4) if current_dice != null else 1
			member.heal(1)
			events.append(CombatantRecoveredEvent.new(member, hours))
	events.append_array(_end(Combatant.Side.PLAYER))
	return events


func _end(side: Combatant.Side) -> Array[CombatEvent]:
	over = true
	winner = side
	return [CombatEndedEvent.new(winner)]


func _reset_turn_budget() -> void:
	Movement.reset_movement(self, active())
	action_used = false
	bonus_action_used = false
	light_attack_weapon = null
	light_attack_thrown = false
	object_interaction_used = false
