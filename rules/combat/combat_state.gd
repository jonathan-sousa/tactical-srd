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
## Le combattant actif a pris sa Fougue ce tour-ci : l'action qu'il a
## regagnée ne peut pas être l'action Magie (ActionSurgeAction).
var surged: bool = false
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

## Tests d'initiative du début du combat, un par combattant, dans l'ordre de
## la liste : ils peuvent attendre une décision (Chance du Halfelin). Voir
## Initiative.roll.
var initiative_tests: Array[D20Test] = []
## Combattants déjà interrogés par une capacité d'initiative (Alert) avant le
## premier tour : chacun ne l'est qu'une fois (Initiative.next_decision).
var initiative_asked: Array[Combatant] = []

var _active_index: int = -1


## Combat d'un groupe : chaque personnage part de la case de départ de même
## rang dans la rencontre, avec les PV et ressources de sa fiche, ou ceux de
## `members` (même ordre) quand il les a dépensés plus tôt dans l'histoire.
##
## `known` : types de monstres déjà étudiés plus tôt dans l'histoire.
## `offer` : quand proposer l'Inspiration héroïque (réglage du joueur).
static func create_party(
	p_encounter: EncounterDef,
	definitions: Array[CharacterDef],
	members: Array[PartyMember] = [],
	known: Array[StringName] = [],
	offer := InspirationOffer.ON_FAILURE
) -> CombatState:
	assert(
		definitions.size() <= p_encounter.player_starts.size(),
		"Rencontre « %s » : pas assez de cases de départ pour le groupe." % p_encounter.id
	)
	var state := CombatState.new()
	state.encounter = p_encounter
	state.known_monsters.assign(known)
	state.inspiration_offer = offer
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
		enemy.lethal = p_encounter.lethal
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
			combatant.display_name = Combatant.numbered(combatant.definition.display_name, combatant.number)


## Personnages joueurs, morts compris, dans l'ordre du groupe.
func party() -> Array[Combatant]:
	var members: Array[Combatant] = []
	for combatant in combatants:
		if combatant.side == Combatant.Side.PLAYER:
			members.append(combatant)
	return members


## Tire l'initiative et commence le premier tour (voir Initiative.roll).
##
## Embuscade : avant l'initiative, chaque ennemi hors de vue tente de se
## cacher. Caché, il aura l'avantage à l'initiative, et ses adversaires le
## désavantage (SRD « Surprise »).
func start(dice: Dice) -> Array[CombatEvent]:
	current_dice = dice
	var events: Array[CombatEvent] = []
	if encounter.ambush:
		for combatant in combatants:
			if combatant.side == Combatant.Side.ENEMY and Stealth.can_hide(self, combatant):
				events.append_array(Stealth.roll_hide(self, combatant, dice, null))

	events.append_array(Initiative.roll(self, dice))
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
	Effects.remove_all_of(self, combatant)
	readied_plans.erase(combatant)
	influence_attempts.erase(combatant)


## L'ordre d'initiative est tiré : premier round, au tour du premier. Les
## égalités et les capacités d'initiative (Alert) peuvent encore changer
## l'ordre avant le premier tour (`begin_first_turn`).
func set_initiative(order: Array[InitiativeEntry]) -> void:
	initiative = order
	round = 1
	_active_index = 0
	turn_count = 1
	_reset_turn_budget()


## Premier tour du combat, une fois l'ordre d'initiative fixé.
func begin_first_turn() -> Array[CombatEvent]:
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


## Un allié de `combatant`, debout (pas neutralisé), est-il à 5 ft de
## `target` ? (Attaque sournoise, Pack Tactics.)
func has_ally_next_to(combatant: Combatant, target: Combatant) -> bool:
	for ally in combatants:
		if (
			ally != combatant
			and ally.side == combatant.side
			and not Conditions.is_incapacitated(self, ally)
			and GridPathfinder.chebyshev(ally.cell, target.cell) <= 1
		):
			return true
	return false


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
	# Engourdi par Sommeil, ou paralysé par Immobilisation de personne, il
	# refait sa sauvegarde avant que le tour passe.
	var ending := active()
	var then := func(next_dice: Dice) -> Array[CombatEvent]:
		return SaveSpells.end_turn(self, ending, _start_next_turn, next_dice)
	events.append_array(SleepSpell.end_turn(self, ending, then, dice))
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
	events.append_array(Effects.expire_rounds(self, active()))
	if active().is_dying():
		assert(dice != null, "Jet contre la mort : il faut des dés pour changer de tour.")
		events.append_array(HitPoints.roll_death_save(self, active(), dice))
	# Un combattant qui reprend connaissance voit les cachés en vue.
	events.append_array(Stealth.reveal_exposed(self, active()))
	# Sous le coup d'une Injonction : à plat ventre, et le tour passe.
	events.append_array(SaveSpells.start_turn(self, active(), dice))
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


## Lâche les décisions en suspens et les déplacements interrompus, quand le
## combat est abandonné (scène quittée en pleine question). Leurs fonctions
## de suite pointent vers cet état : sans cela, l'état et elles se
## retiendraient l'un l'autre, et RefCounted ne les libérerait jamais.
func release() -> void:
	pending = null
	suspended_moves.clear()
	initiative_tests.clear()
	initiative_asked.clear()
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
	var turn_of := active()
	var events := _rout()
	var active_fled := turn_of != null and not combatants.has(turn_of)
	events.append_array(_check_sides())
	# Le fuyard dont c'était le tour : le tour passe au suivant, si le combat
	# continue (des personnages mourants à stabiliser).
	if active_fled and not over:
		events.append_array(pass_turn(current_dice))
	return events


## Moral : assez d'ennemis hors de combat (`EncounterDef.flee_threshold`),
## ou leur chef (`EncounterDef.leader`), et ceux qui tiennent encore debout
## s'enfuient.
func _rout() -> Array[CombatEvent]:
	if encounter.flee_threshold <= 0 and encounter.leader == null:
		return []
	var down := 0
	var leader_down := false
	var standing: Array[Combatant] = []
	for combatant in combatants:
		if combatant.side != Combatant.Side.ENEMY:
			continue
		if combatant.is_down():
			down += 1
			leader_down = leader_down or combatant.definition == encounter.leader
		else:
			standing.append(combatant)
	var routed := leader_down or (encounter.flee_threshold > 0 and down >= encounter.flee_threshold)
	if not routed or standing.is_empty():
		return []
	for combatant in standing:
		remove_combatant(combatant)
	return [EnemiesFledEvent.new(standing)]


## Suite de `check_end` : un camp a-t-il encore quelqu'un en lice ?
func _check_sides() -> Array[CombatEvent]:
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
	surged = false
