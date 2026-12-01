# gdlint: disable=max-file-lines, max-public-methods
# Exemption temporaire (plan qualité 1.7.2) : à retirer au découpage de Q2.
## État complet d'un combat : grille, combattants, initiative, tour en cours.
##
## Ne contient aucune référence à un Node : il pourra être sérialisé plus
## tard (état initial + liste des actions jouées) pour sauvegarder en combat.
## On ne le modifie qu'à travers les actions (rules/actions/).
class_name CombatState
extends RefCounted

## Nature d'une attaque selon l'arme et la distance : au corps à corps (dans
## l'allonge), à distance (tir ou lancer, dans la portée longue), ou
## impossible.
enum AttackKind { NONE, MELEE, RANGED }

## Quand proposer l'Inspiration héroïque (réglage du joueur) : après un
## échec (attaque ratée, test raté, jet contre la mort raté), après chaque
## dé (d20 et dégâts), ou jamais.
enum InspirationOffer { ON_FAILURE, ON_EVERY_DIE, NEVER }

const FEET_PER_SQUARE := 5
## Le Ralentissement (maîtrise Slow) retire 10 ft de vitesse, soit 2 cases.
const SLOW_SQUARES := 2
## Pas de case (Pousser sans place où repousser…).
const NO_CELL := Vector2i(-1, -1)

## Abri partiel (SRD « Cover ») : +2 à la CA.
const HALF_COVER_BONUS := 2

## DD de l'action Se cacher (SRD « Hide »).
const HIDE_DC := 15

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

var is_over: bool = false
## Plus d'ennemi debout, mais des personnages encore mourants : le combat
## continue le temps de les stabiliser (voir `check_end`).
var aftermath: bool = false
## Dés de l'action en cours (voir Action.execute), pour la fin du combat.
var current_dice: Dice
## Camp vainqueur, valable seulement quand `is_over` est vrai.
var winner: Combatant.Side = Combatant.Side.PLAYER

# Tests d'initiative du début du combat, un par combattant, dans l'ordre de
# la liste : ils peuvent attendre une décision (Chance du Halfelin).
var _initiative_tests: Array[D20Test] = []

var _active_index: int = -1


## Combat d'un seul personnage joueur. `player_hp` : ses PV au début du
## combat (ceux qui lui restent dans l'histoire). Par défaut, ses PV maximum.
static func create(p_encounter: EncounterDef, player: CharacterDef, player_hp: int = -1) -> CombatState:
	var party_defs: Array[CharacterDef] = [player]
	var state := create_party(p_encounter, party_defs)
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
	party_defs: Array[CharacterDef],
	members: Array[PartyMember] = [],
	known: Array[StringName] = []
) -> CombatState:
	assert(
		party_defs.size() <= p_encounter.player_starts.size(),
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
	for i in party_defs.size():
		var member := Combatant.new(party_defs[i], Combatant.Side.PLAYER, p_encounter.player_starts[i])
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
			if combatant.side == Combatant.Side.ENEMY and can_hide(combatant):
				events.append_array(roll_hide(combatant, dice, false))

	_initiative_tests.clear()
	for combatant in combatants:
		var mode := Dice.RollMode.NORMAL
		if is_hidden(combatant):
			mode = Dice.RollMode.ADVANTAGE
		elif not hidden_enemies_of(combatant).is_empty():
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


## L'ordre d'initiative est fixé : on l'annonce. Alert : juste après,
## échange possible avec un allié ; le premier tour attend la réponse (voir
## InitiativeSwapWindow).
func after_initiative_ties() -> Array[CombatEvent]:
	var events: Array[CombatEvent] = [InitiativeRolledEvent.new(initiative)]
	var window := InitiativeSwapWindow.open(self)
	if window != null:
		pending = window
		return events
	events.append(TurnStartedEvent.new(active(), round))
	return events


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
	var assist := assist_for(test.combatant, test.label) if test.kind == D20Test.Kind.ABILITY_CHECK else null
	if assist != null:
		# Action Aider : avantage, qui annule un désavantage (armure lourde).
		effects.erase(assist)
		var disadvantage := 1 if test.mode == Dice.RollMode.DISADVANTAGE else 0
		test.mode = AdvantageResolver.combine(1, disadvantage)
		events.append(CheckAssistedEvent.new(test.combatant, assist.source, assist.skill))
	test.roll = dice.roll_d20(test.mode)
	events.append_array(continue_test(test, dice))
	return events


## Cette façon d'influencer `target` a-t-elle déjà échoué ?
func influence_tried(target: Combatant, skill: StringName) -> bool:
	return influence_attempts.has(target) and (influence_attempts[target] as Array).has(skill)


func note_influence(target: Combatant, skill: StringName) -> void:
	if not influence_attempts.has(target):
		influence_attempts[target] = []
	(influence_attempts[target] as Array).append(skill)


## Un combattant quitte le combat (il s'enfuit ou se rend, action
## Influencer) : il disparaît du plateau et de l'initiative, avec ses effets
## et ceux qu'il a donnés (une prise cesse).
func remove_combatant(combatant: Combatant) -> void:
	for i in initiative.size():
		if initiative[i].combatant == combatant:
			if i < _active_index:
				_active_index -= 1
			initiative.remove_at(i)
			break
	combatants.erase(combatant)
	for effect: Effect in effects.duplicate():
		if effect.target == combatant or effect.source == combatant:
			effects.erase(effect)
	readied_plans.erase(combatant)
	influence_attempts.erase(combatant)


## Le groupe connaît-il ce type de créature ? Les personnages, toujours ;
## un monstre, une fois étudié (action Étudier).
func knows(definition: CharacterDef) -> bool:
	return not definition.is_monster or known_monsters.has(definition.id)


## Aide (action Aider) qui vaut pour le prochain test de `skill` de ce
## combattant, ou `null`.
func assist_for(combatant: Combatant, skill: StringName) -> Effect:
	for effect in effects:
		if effect.id == Effect.ASSISTED and effect.target == combatant and effect.skill == skill:
			return effect
	return null


## Reprend un test d20 : Chance du Halfelin sur un 1, puis Inspiration
## héroïque selon le réglage (InspirationOffer), puis la suite du test.
func continue_test(test: D20Test, dice: Dice) -> Array[CombatEvent]:
	if not test.luck_used and test.combatant.is_lucky() and test.has_a_one():
		pending = LuckWindow.new(test)
		return []
	if not test.inspiration_used and test.combatant.heroic_inspiration and _offers_inspiration(not test.is_success()):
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
	return attacker.heroic_inspiration and inspiration_offer == InspirationOffer.ON_EVERY_DIE


## Premier tour du combat, après la réponse à l'échange d'Alert.
func begin_first_turn() -> Array[CombatEvent]:
	_reset_turn_budget()
	return [TurnStartedEvent.new(active(), round)]


## Combattant dont c'est le tour.
func active() -> Combatant:
	if _active_index < 0:
		return null
	return initiative[_active_index].combatant


# Division entière voulue (30 ft / 5 = 6 cases) : on fait taire
# l'avertissement de Godot qui signale toute division entre deux int.
## Vitesse en cases, Ralentissement compris. Nulle pour un combattant
## inconscient ou agrippé (conditions Unconscious et Grappled : « Speed 0 »).
@warning_ignore("integer_division")
func speed_in_squares(combatant: Combatant) -> int:
	if combatant.is_down() or is_grappled(combatant):
		return 0
	var squares := combatant.definition.speed_feet / FEET_PER_SQUARE
	if has_effect(combatant, Effect.SLOWED):
		squares -= SLOW_SQUARES
	return maxi(squares, 0)


## Bonus d'abri de `target` contre une attaque de `attacker` depuis sa case.
func cover_bonus(attacker: Combatant, target: Combatant) -> int:
	return cover_between(attacker, attacker.position, target, target.position)


## Bonus d'abri de `target` en `to` contre `attacker` en `from` : abri
## partiel si le segment entre les centres des deux cases traverse un muret
## ou la case d'une autre créature vivante, alliée ou ennemie (SRD « Cover »).
## Une créature cachée de l'attaquant ne compte pas : il ignore qu'elle est
## là. Les obstacles, eux, sont un abri total : on ne peut pas viser à
## travers (voir `has_line_of_sight_to`). Écart : voir docs/rules-deviations.md.
func cover_between(attacker: Combatant, from: Vector2i, target: Combatant, to: Vector2i) -> int:
	return HALF_COVER_BONUS if not cover_cells_between(attacker, from, target, to).is_empty() else 0


## Cases qui donnent un abri à `target` contre `attacker` (murets et
## créatures sur la ligne de tir), pour les montrer au joueur.
func cover_cells(attacker: Combatant, target: Combatant) -> Array[Vector2i]:
	return cover_cells_between(attacker, attacker.position, target, target.position)


func cover_cells_between(attacker: Combatant, from: Vector2i, target: Combatant, to: Vector2i) -> Array[Vector2i]:
	var screens: Array[Vector2i] = encounter.low_walls.duplicate()
	for combatant in combatants:
		if combatant == attacker or combatant == target or combatant.is_dead or is_hidden_from(combatant, attacker):
			continue
		screens.append(combatant.position)
	var crossed: Array[Vector2i] = []
	for cell in screens:
		if LineOfSight.crosses_any(from, to, [cell]):
			crossed.append(cell)
	return crossed


## Combattant vivant sur cette case (même inconscient ou caché), ou `null`.
## Un mort ne compte plus : sa case est libre.
func combatant_at(cell: Vector2i) -> Combatant:
	for combatant in combatants:
		if not combatant.is_dead and combatant.position == cell:
			return combatant
	return null


## Cases que `mover` ne peut pas traverser : celles des ennemis vivants et
## conscients qu'il sait là. Un ennemi caché n'y figure pas : on ignore où il
## est, et on peut le heurter en entrant dans sa case (voir `walk`).
func blocking_cells(mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		if _is_known_enemy(mover, combatant) and not combatant.is_down():
			cells.append(combatant.position)
	# En traînant une créature agrippée, on ne traverse personne : elle
	# finirait dans la case d'un autre (décision de MJ).
	if not grappled_by(mover).is_empty():
		cells.append_array(pass_through_cells(mover))
	return cells


## Cases que `mover` traverse sans pouvoir s'y arrêter (SRD « Moving Around
## Other Creatures ») : celles de ses alliés vivants, et celles des ennemis
## neutralisés (Incapacitated : à 0 PV, inconscients).
func pass_through_cells(mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		if combatant == mover or combatant.is_dead:
			continue
		if combatant.side == mover.side or (_is_known_enemy(mover, combatant) and combatant.is_down()):
			cells.append(combatant.position)
	return cells


## Cases de créatures qui sont un terrain difficile pour `mover` : « Another
## creature's space is Difficult Terrain for you unless that creature is
## Tiny or your ally ». Parmi les cases qu'il peut traverser, celles des
## ennemis neutralisés (aucune créature Tiny dans le jeu).
func creature_difficult_cells(mover: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for combatant in combatants:
		if _is_known_enemy(mover, combatant) and combatant.is_down():
			cells.append(combatant.position)
	return cells


func _is_known_enemy(mover: Combatant, other: Combatant) -> bool:
	return other != mover and not other.is_dead and other.side != mover.side and not is_hidden_from(other, mover)


func find_path(mover: Combatant, destination: Vector2i) -> Array[Vector2i]:
	return pathfinder.find_path(
		mover.position,
		destination,
		blocking_cells(mover),
		pass_through_cells(mover),
		creature_difficult_cells(mover),
		step_surcharge(mover)
	)


## Coût en cases de `path` pour `mover` (terrain difficile, reptation et
## créature traînée compris).
func path_cost(mover: Combatant, path: Array[Vector2i]) -> int:
	return pathfinder.path_cost(path, creature_difficult_cells(mover), step_surcharge(mover))


## Surcoût de chaque case pour `mover` : 1 s'il rampe, 1 de plus s'il
## traîne une créature agrippée (« every foot of movement costs it 1 extra
## foot unless you are Tiny or two or more sizes smaller than it »).
func step_surcharge(mover: Combatant) -> int:
	var surcharge := 1 if is_crawling(mover) else 0
	for target in grappled_by(mover):
		var size := target.definition.size
		if size != CharacterDef.Size.TINY and size > mover.definition.size - 2:
			return surcharge + 1
	return surcharge


## À terre, on ne se déplace qu'en rampant, ou en se relevant d'abord (SRD
## « Prone » : « Your only movement options are to crawl or to spend an
## amount of movement equal to half your Speed… to right yourself »).
func is_crawling(mover: Combatant) -> bool:
	return has_effect(mover, Effect.PRONE)


## Case de terrain difficile du décor ?
func is_difficult_terrain(cell: Vector2i) -> bool:
	return pathfinder.is_difficult(cell)


## Cases où le combattant actif peut aller avec son déplacement restant.
func reachable_cells() -> Dictionary[Vector2i, int]:
	var mover := active()
	return reachable_from(mover, mover.position, movement_left)


## Cases où `mover` pourrait finir un déplacement d'au plus `budget` cases
## parti de `from`, avec leur coût.
func reachable_from(mover: Combatant, from: Vector2i, budget: int) -> Dictionary[Vector2i, int]:
	return pathfinder.reachable_cells(
		from,
		budget,
		blocking_cells(mover),
		pass_through_cells(mover),
		creature_difficult_cells(mover),
		step_surcharge(mover)
	)


## Allonge de l'arme en cases : 5 ft = cases adjacentes, diagonales comprises.
func is_within_reach(attacker: Combatant, target: Combatant, weapon: WeaponDef) -> bool:
	return is_cell_within_reach(attacker, target.position, weapon)


@warning_ignore("integer_division")
func is_cell_within_reach(attacker: Combatant, cell: Vector2i, weapon: WeaponDef) -> bool:
	var reach := maxi(weapon.reach_feet / FEET_PER_SQUARE, 1)
	return GridPathfinder.chebyshev(attacker.position, cell) <= reach


## `observer` voit-il `target` ? Il doit être conscient, avoir une ligne
## de vue dégagée, et `target` ne doit pas être caché de lui (condition
## Invisible).
func can_see(observer: Combatant, target: Combatant) -> bool:
	if observer.is_down() or is_hidden_from(target, observer):
		return false
	return line_of_sight.is_clear(observer.position, target.position)


## Aucun obstacle entre `observer` et cette case ? Sinon la case est
## derrière un abri total : on ne peut pas la viser.
func has_line_of_sight_to(observer: Combatant, cell: Vector2i) -> bool:
	return line_of_sight.is_clear(observer.position, cell)


## Distance en pieds entre deux combattants (5 ft par case, diagonales
## comprises).
func distance_feet(a: Combatant, b: Combatant) -> int:
	return GridPathfinder.chebyshev(a.position, b.position) * FEET_PER_SQUARE


## Attaque au corps à corps si la cible est dans l'allonge d'une arme de
## corps à corps ; sinon attaque à distance si l'arme se tire ou se lance et
## que la cible est dans sa portée longue.
func attack_kind(attacker: Combatant, target: Combatant, weapon: WeaponDef) -> AttackKind:
	return attack_kind_at(attacker, target.position, weapon)


## Même chose pour une case visée (attaque à l'aveugle).
func attack_kind_at(attacker: Combatant, cell: Vector2i, weapon: WeaponDef) -> AttackKind:
	if weapon.kind == WeaponDef.Kind.MELEE and is_cell_within_reach(attacker, cell, weapon):
		return AttackKind.MELEE
	var distance := GridPathfinder.chebyshev(attacker.position, cell) * FEET_PER_SQUARE
	if weapon.has_range() and distance <= weapon.range_long_feet:
		return AttackKind.RANGED
	return AttackKind.NONE


# --- Se cacher et trouver ------------------------------------------------------


## Caché (action Se cacher réussie, pas encore trouvé) ?
func is_hidden(combatant: Combatant) -> bool:
	return has_effect(combatant, Effect.HIDDEN)


## `target` est-il caché de `observer` ? On ne se cache que de ses ennemis.
func is_hidden_from(target: Combatant, observer: Combatant) -> bool:
	return target.side != observer.side and is_hidden(target)


## DD pour trouver un combattant caché : le total de son jet de Discrétion.
func hide_dc(combatant: Combatant) -> int:
	for effect in effects:
		if effect.target == combatant and effect.id == Effect.HIDDEN:
			return effect.value
	return 0


## Ennemis vivants cachés de `observer`.
func hidden_enemies_of(observer: Combatant) -> Array[Combatant]:
	var hidden: Array[Combatant] = []
	for enemy in living_enemies_of(observer):
		if is_hidden(enemy):
			hidden.append(enemy)
	return hidden


## Peut-il se cacher ici ? Il faut être hors de la ligne de vue de tout
## ennemi conscient. Sur notre grille, un obstacle qui coupe la vue est un
## abri total : la condition d'abri est remplie du même coup.
func can_hide(combatant: Combatant) -> bool:
	return is_out_of_sight_at(combatant, combatant.position)


## Cette case est-elle hors de la ligne de vue de tous les ennemis
## conscients de `combatant` ?
func is_out_of_sight_at(combatant: Combatant, cell: Vector2i) -> bool:
	for enemy in living_enemies_of(combatant):
		if not enemy.is_down() and sees_cell_of(enemy, combatant, cell):
			return false
	return true


## Ennemis conscients qui voient `combatant` là où il est : ceux qui
## l'empêchent de se cacher, et contre qui Esquiver joue.
func enemies_seeing(combatant: Combatant) -> Array[Combatant]:
	var seeing: Array[Combatant] = []
	for enemy in living_enemies_of(combatant):
		if not enemy.is_down() and sees_cell_of(enemy, combatant, combatant.position):
			seeing.append(enemy)
	return seeing


## `observer` a-t-il une vue dégagée sur `hider` s'il était en `cell` ? Les
## obstacles cachent tout le monde. Discrétion naturelle du Halfelin : une
## créature vivante d'au moins une taille de plus que lui le cache aussi.
func sees_cell_of(observer: Combatant, hider: Combatant, cell: Vector2i) -> bool:
	if not line_of_sight.is_clear(observer.position, cell):
		return false
	if not hider.definition.has_trait(CharacterDef.NATURALLY_STEALTHY):
		return true
	var screens: Array[Vector2i] = []
	for combatant in combatants:
		if (
			combatant != hider
			and combatant != observer
			and not combatant.is_dead
			and combatant.definition.size > hider.definition.size
		):
			screens.append(combatant.position)
	return not LineOfSight.crosses_any(observer.position, cell, screens)


## Jet de Dextérité (Discrétion) contre DD 15. En cas de réussite, le
## combattant est caché et son total devient le DD pour le trouver.
func roll_hide(combatant: Combatant, dice: Dice, bonus_action: bool) -> Array[CombatEvent]:
	var bonus := combatant.definition.skill_bonus(CharacterDef.STEALTH)
	# Une armure lourde ou intermédiaire peut gêner la Discrétion.
	var mode := Dice.RollMode.DISADVANTAGE if combatant.definition.stealth_disadvantage else Dice.RollMode.NORMAL
	var test := D20Test.new(combatant, D20Test.Kind.ABILITY_CHECK, D20Test.STEALTH, mode, bonus, HIDE_DC)
	test.finish = func(roll: D20Roll, _dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= HIDE_DC
		var event := HideAttemptedEvent.new(combatant, roll.natural, bonus, success, bonus_action)
		event.lucky = roll.luck_rerolls > 0
		if success:
			add_effect(Effect.new(Effect.HIDDEN, combatant, combatant, Effect.Expiry.UNTIL_REMOVED, event.total))
		return [event]
	return roll_test(test, dice)


## Le combattant n'est plus caché. Renvoie l'événement, ou rien s'il ne
## l'était pas. `observer` : l'ennemi qui l'a trouvé, s'il y en a un.
func reveal(combatant: Combatant, reason: StringName, observer: Combatant = null) -> Array[CombatEvent]:
	if not remove_effect(combatant, Effect.HIDDEN):
		return []
	return [RevealedEvent.new(combatant, combatant.position, reason, observer)]


## Perception passive (SRD « Passive Perception ») : 10 + bonus de Sagesse
## (Perception). Aucun effet du jeu ne donne l'avantage ou le désavantage
## en Perception : pas de +5 ni de -5 pour l'instant.
func passive_perception(combatant: Combatant) -> int:
	return 10 + combatant.definition.skill_bonus(CharacterDef.PERCEPTION)


## Règle de MJ (docs/rules-deviations.md) : un caché est trouvé dès qu'un
## ennemi conscient a une vue dégagée sur lui, sauf `skip`, le caché dont
## le tour est en cours (il peut encore sortir de sa cachette et frapper).
## Vérifié à la fin de chaque déplacement et à chaque changement de tour.
func reveal_exposed(skip: Combatant = null) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for hidden in combatants:
		if hidden == skip or hidden.is_dead or not is_hidden(hidden):
			continue
		for enemy in living_enemies_of(hidden):
			if not enemy.is_down() and sees_cell_of(enemy, hidden, hidden.position):
				events.append_array(reveal(hidden, RevealedEvent.SEEN, enemy))
				break
	return events


## Règle de MJ : un ennemi conscient qui voit la case où passe le caché, et
## dont la Perception passive atteint le total de sa Discrétion, le
## remarque. `null` si personne ne le remarque.
func _noticer(hidden: Combatant, cell: Vector2i) -> Combatant:
	for enemy in living_enemies_of(hidden):
		if not enemy.is_down() and sees_cell_of(enemy, hidden, cell) and passive_perception(enemy) >= hide_dc(hidden):
			return enemy
	return null


## Ennemis debout au contact de `combatant` (à 5 ft) qui le voient.
func hostiles_next_to(combatant: Combatant) -> Array[Combatant]:
	var hostiles: Array[Combatant] = []
	for enemy in living_enemies_of(combatant):
		if GridPathfinder.chebyshev(enemy.position, combatant.position) <= 1 and can_see(enemy, combatant):
			hostiles.append(enemy)
	return hostiles


## Ennemis vivants (debout, inconscients ou cachés) de `combatant`.
func living_enemies_of(combatant: Combatant) -> Array[Combatant]:
	var enemies: Array[Combatant] = []
	for other in combatants:
		if other.side != combatant.side and not other.is_dead:
			enemies.append(other)
	return enemies


## Passe au prochain combattant vivant ; nouveau round quand on revient au
## début de l'initiative. Un combattant mourant fait son jet contre la mort
## au début de son tour : il faut alors des dés.
func advance_turn(dice: Dice = null) -> Array[CombatEvent]:
	var events := _squeezed(active())
	events.append_array(_expire_effects(active(), Effect.Expiry.END_OF_SOURCE_TURN))
	# Ce qui dure jusqu'à la fin du prochain tour de ce combattant finira au
	# bout de celui-là.
	for effect in effects:
		if effect.source == active() and effect.expiry == Effect.Expiry.END_OF_SOURCE_NEXT_TURN:
			effect.expiry = Effect.Expiry.END_OF_SOURCE_TURN
	# Fin du tour : un caché resté en vue est trouvé.
	events.append_array(reveal_exposed())
	for i in initiative.size():
		_active_index += 1
		if _active_index >= initiative.size():
			_active_index = 0
			round += 1
		if not active().is_dead:
			break
	turn_count += 1
	_reset_turn_budget()
	# La réaction revient au début du tour de son propriétaire.
	active().reaction_available = true
	events.append(TurnStartedEvent.new(active(), round))
	events.append_array(_expire_effects(active(), Effect.Expiry.START_OF_SOURCE_TURN))
	if active().is_dying():
		assert(dice != null, "Jet contre la mort : il faut des dés pour changer de tour.")
		events.append_array(HitPoints.roll_death_save(self, active(), dice))
	# Un combattant qui reprend connaissance voit les cachés en vue.
	events.append_array(reveal_exposed(active()))
	return events


## Applique un effet et prévient la présentation. Le Ralentissement réduit
## aussitôt le déplacement restant si la cible joue en ce moment ; une prise
## l'annule (vitesse 0).
func apply_effect(effect: Effect) -> Array[CombatEvent]:
	var was_slowed := has_effect(effect.target, Effect.SLOWED)
	add_effect(effect)
	if effect.id == Effect.SLOWED and not was_slowed and effect.target == active():
		movement_left = maxi(movement_left - SLOW_SQUARES, 0)
	if effect.id == Effect.GRAPPLED and effect.target == active():
		movement_left = 0
	return [EffectAppliedEvent.new(effect.target, effect.id)]


## Déplace `mover` case par case le long de `path`, en décomptant son
## déplacement. Avant chaque pas qui le ferait sortir de l'allonge d'un
## ennemi capable de réagir, le déplacement s'arrête et une fenêtre de
## réaction s'ouvre (voir ReactionWindow). `already_asked` : combattants
## déjà sollicités pour le premier pas, quand un déplacement reprend.
##
## Chaque pas coûte 1 case, 2 en terrain difficile (voir GridPathfinder).
## On traverse la case d'un allié ou d'un ennemi neutralisé sans pouvoir s'y
## arrêter volontairement. Arrêté de force dans une telle case (heurt, mise
## à terre en chemin), il y reste ; s'il y est encore à la fin de son tour,
## il tombe à terre (voir `advance_turn`).
##
## Une créature qu'il agrippe le suit (« The grappler can drag or carry
## you ») : dès qu'elle n'est plus à son contact, elle prend la case qu'il
## vient de quitter. Ce déplacement forcé ne provoque pas d'attaque
## d'opportunité, et elle ne quitte pas l'allonge de celui qui la traîne.
##
## Règles de MJ sur les cachés (docs/rules-deviations.md) :
## - entrer dans la case d'un ennemi caché le heurte : le déplacement
##   s'arrête sur la case d'avant, et il est trouvé ;
## - un caché qui passe en vue d'un ennemi à la Perception passive
##   suffisante est remarqué sur cette case, et la suite du trajet est vue ;
## - à la fin du déplacement, les cachés que `mover` voit sont trouvés.
func walk(
	mover: Combatant, path: Array[Vector2i], already_asked: Array[Combatant] = [], spend: bool = true
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var trip := _Trip.new(mover, is_hidden(mover), grappled_by(mover))
	var difficult := creature_difficult_cells(mover)
	var surcharge := step_surcharge(mover)
	for i in path.size():
		var blocker := _hidden_enemy_at(mover, path[i])
		if blocker != null:
			events.append_array(trip.flush())
			events.append_array(reveal(blocker, RevealedEvent.BUMPED, mover))
			events.append_array(reveal_exposed(mover))
			return events
		var skip: Array[Combatant] = []
		if i == 0:
			skip = already_asked
		var reactor := _opportunity_reactor(mover, mover.position, path[i], skip)
		if reactor != null:
			events.append_array(trip.flush())
			var asked := skip.duplicate()
			asked.append(reactor)
			var window := ReactionWindow.new(reactor, mover, path.slice(i), asked)
			window.crawling = is_crawling(mover)
			window.spend_movement = spend
			pending = window
			events.append(ReactionTriggeredEvent.new(reactor, mover))
			return events
		trip.step(path[i])
		if spend:
			movement_left -= pathfinder.step_cost(path[i], difficult, surcharge)
		if trip.unseen:
			var noticer := _noticer(mover, path[i])
			if noticer != null:
				events.append_array(trip.flush())
				events.append_array(reveal(mover, RevealedEvent.NOTICED, noticer))
				trip.unseen = false
		# Action préparée : le pas fini, son déclencheur peut s'être produit.
		var fired := _next_ready_trigger()
		if not fired.is_empty():
			events.append_array(trip.flush())
			var move: ReactionWindow = null
			if i + 1 < path.size():
				move = ReactionWindow.new(fired[0], mover, path.slice(i + 1), [])
				move.crawling = is_crawling(mover)
				move.spend_movement = spend
			events.append_array(_open_ready_window(fired[0], fired[1], move))
			return events
	events.append_array(trip.flush())
	events.append_array(reveal_exposed(mover))
	return events


# Un trajet en cours : les cases parcourues par `mover` depuis le dernier
# événement, et celles des créatures qu'il traîne.
#
# Note GDScript : une classe interne (`class`) se déclare dans le fichier
# d'une autre ; elle n'a pas de nom global.
class _Trip:
	var mover: Combatant
	var unseen: bool
	var dragged: Array[Combatant] = []
	var _from: Vector2i
	var _walked: Array[Vector2i] = []
	var _dragged_from: Array[Vector2i] = []
	var _dragged_paths: Array[Array] = []

	func _init(p_mover: Combatant, p_unseen: bool, p_dragged: Array[Combatant]) -> void:
		mover = p_mover
		unseen = p_unseen
		dragged = p_dragged
		_from = p_mover.position
		for target in dragged:
			_dragged_from.append(target.position)
			_dragged_paths.append([])

	## Un pas de `mover` ; une créature traînée qui n'est plus à son contact
	## prend la case qu'il quitte.
	func step(cell: Vector2i) -> void:
		var left := mover.position
		mover.position = cell
		_walked.append(cell)
		for k in dragged.size():
			if GridPathfinder.chebyshev(dragged[k].position, cell) > 1:
				dragged[k].position = left
				_dragged_paths[k].append(left)

	## Événements des pas faits depuis le dernier appel.
	func flush() -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		if not _walked.is_empty():
			events.append(MovedEvent.new(mover, _from, _walked, unseen))
			_from = mover.position
			_walked = []
		for k in dragged.size():
			if not _dragged_paths[k].is_empty():
				var path: Array[Vector2i] = []
				path.assign(_dragged_paths[k])
				events.append(MovedEvent.new(dragged[k], _dragged_from[k], path, false, true))
				_dragged_from[k] = dragged[k].position
				_dragged_paths[k] = []
		return events


## Reprend le déplacement suspendu par `window` une fois la réaction jouée,
## si celui qui se déplaçait tient encore debout. Mis à terre, repoussé ou
## agrippé par la réaction, il s'arrête là où il est : le trajet prévu ne
## tient plus (il garde le déplacement qui lui reste).
func resume_movement(window: ReactionWindow) -> Array[CombatEvent]:
	if window == null or window.mover.is_down() or is_over:
		return []
	var mover := window.mover
	if mover.position != window.origin or speed_in_squares(mover) == 0 or (is_crawling(mover) and not window.crawling):
		return []
	if window.remaining_path.is_empty():
		return []
	return walk(mover, window.remaining_path, window.asked, window.spend_movement)


# --- Préparer --------------------------------------------------------------------


## Prépare une action (ReadyAction) : effet Préparé jusqu'au début de son
## prochain tour. Les ennemis qui remplissent déjà le déclencheur ne le
## déclencheront pas : il faut qu'un ennemi le remplisse sans le remplir
## avant.
func ready(plan: ReadiedPlan) -> Array[CombatEvent]:
	add_effect(Effect.new(Effect.READIED, plan.combatant, plan.combatant, Effect.Expiry.START_OF_SOURCE_TURN))
	plan.seen = _ready_targets(plan)
	readied_plans[plan.combatant] = plan
	return [ReadiedEvent.new(plan)]


## Action préparée de ce combattant, ou `null` (aucune, ou plus valable).
func readied_plan(combatant: Combatant) -> ReadiedPlan:
	if not has_effect(combatant, Effect.READIED):
		return null
	return readied_plans.get(combatant)


## L'action préparée est jouée : elle n'est plus prête.
func clear_readied(combatant: Combatant) -> void:
	remove_effect(combatant, Effect.READIED)
	remove_effect(combatant, Effect.CONCENTRATING)
	readied_plans.erase(combatant)


## Suite de chaque action, quand plus rien n'attend : les déplacements
## suspendus par une action préparée reprennent, puis le déclencheur d'une
## action préparée peut s'être produit (un ennemi sorti de sa cachette pour
## attaquer, un autre repoussé à portée…).
func after_action() -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	while pending == null and not is_over and not suspended_moves.is_empty():
		events.append_array(resume_movement(suspended_moves.pop_back()))
	if pending != null or is_over:
		return events
	var fired := _next_ready_trigger()
	if not fired.is_empty():
		events.append_array(_open_ready_window(fired[0], fired[1], null))
	return events


func _open_ready_window(readier: Combatant, trigger: Combatant, move: ReactionWindow) -> Array[CombatEvent]:
	var plan := readied_plans[readier]
	pending = ReadyWindow.new(readier, trigger, plan, move)
	return [ReadyTriggeredEvent.new(readier, trigger, plan)]


## Premier déclencheur d'action préparée qui vient de se produire :
## [combattant prêt, ennemi qui déclenche], ou [] s'il n'y en a pas. Met à
## jour ce que chaque combattant prêt voyait. Rien pendant son propre tour,
## ni s'il est neutralisé ou a déjà pris sa réaction.
func _next_ready_trigger() -> Array:
	if pending != null or is_over:
		return []
	for readier in combatants:
		var plan := readied_plan(readier)
		if plan == null:
			continue
		var current := _ready_targets(plan)
		var fresh: Array[Combatant] = []
		for enemy in current:
			if not plan.seen.has(enemy):
				fresh.append(enemy)
		plan.seen = current
		if fresh.is_empty() or readier == active() or readier.is_down() or not readier.reaction_available:
			continue
		return [readier, fresh[0]]
	return []


## Ennemis qui remplissent le déclencheur de `plan` en ce moment : vus du
## combattant prêt, et au contact (ADJACENT), à portée de son arme
## (IN_RANGE), ou simplement vus (APPEARS).
func _ready_targets(plan: ReadiedPlan) -> Array[Combatant]:
	var readier := plan.combatant
	var found: Array[Combatant] = []
	for enemy in living_enemies_of(readier):
		if not can_see(readier, enemy):
			continue
		match plan.trigger:
			ReadyAction.ADJACENT:
				if GridPathfinder.chebyshev(readier.position, enemy.position) > 1:
					continue
			ReadyAction.IN_RANGE:
				if attack_kind_at(readier, enemy.position, plan.weapon) == AttackKind.NONE:
					continue
		found.append(enemy)
	return found


## Ennemi caché de `mover` sur cette case, ou `null`.
func _hidden_enemy_at(mover: Combatant, cell: Vector2i) -> Combatant:
	for combatant in combatants:
		if not combatant.is_dead and combatant.position == cell and is_hidden_from(combatant, mover):
			return combatant
	return null


## Autres combattants vivants sur la case de `combatant`.
func sharing_cell(combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for other in combatants:
		if other != combatant and not other.is_dead and other.position == combatant.position:
			found.append(other)
	return found


## Fin de tour dans l'espace d'une autre créature (SRD « Moving Around Other
## Creatures ») : « you have the Prone condition unless you are Tiny or are
## of a larger size than the other creature ».
func _squeezed(combatant: Combatant) -> Array[CombatEvent]:
	if combatant == null or combatant.is_dead or has_effect(combatant, Effect.PRONE):
		return []
	for other in sharing_cell(combatant):
		if combatant.definition.size <= other.definition.size and combatant.definition.size != CharacterDef.Size.TINY:
			return apply_effect(Effect.new(Effect.PRONE, combatant, combatant, Effect.Expiry.UNTIL_REMOVED))
	return []


# --- Objets au sol -------------------------------------------------------------


## Arme de cet identifiant posée sur `cell`, ou `null`.
func item_at(cell: Vector2i, weapon_id: StringName) -> GroundItem:
	for item in ground:
		if item.cell == cell and item.weapon.id == weapon_id:
			return item
	return null


## Armes posées sur `cell`.
func items_at(cell: Vector2i) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for item in ground:
		if item.cell == cell:
			found.append(item)
	return found


## Armes que `actor` peut ramasser : dans sa case ou une case voisine (décision
## de MJ : à portée de main). Sa propre case d'abord.
func items_in_reach(actor: Combatant) -> Array[GroundItem]:
	var found: Array[GroundItem] = []
	for item in ground:
		if item.cell == actor.position:
			found.append(item)
	for item in ground:
		if item.cell != actor.position and GridPathfinder.chebyshev(item.cell, actor.position) <= 1:
			found.append(item)
	return found


## Première arme de cet identifiant que `actor` peut ramasser, ou `null`.
func item_in_reach(actor: Combatant, weapon_id: StringName) -> GroundItem:
	for item in items_in_reach(actor):
		if item.weapon.id == weapon_id:
			return item
	return null


## Inconscient : il lâche ce qu'il tient, dans sa case (SRD « Unconscious » :
## « you drop whatever you're holding »).
func drop_held(combatant: Combatant) -> Array[CombatEvent]:
	if combatant.held.is_empty():
		return []
	var dropped: Array[WeaponDef] = combatant.held.duplicate()
	for weapon in dropped:
		combatant.release(weapon)
		var item := GroundItem.new(weapon, combatant.position, combatant)
		if weapon.kind == WeaponDef.Kind.ITEM:
			# Les charges de la baguette restent dans la baguette.
			item.charges = combatant.quantity_of(weapon.id)
			combatant.quantities.erase(weapon.id)
		ground.append(item)
	return [WeaponsDroppedEvent.new(combatant, dropped, combatant.position)]


## Arme de son attaque d'opportunité : la première arme de corps à corps en
## main avec laquelle il peut frapper sans rien sortir (une réaction ne fait
## pas partie de l'action Attaque), sinon la frappe à mains nues.
##
## Un monstre pourrait frapper à mains nues, mais son IA ne le fait jamais
## (décision du commanditaire : il cherche à tuer). Sans arme de corps à
## corps en main, il ne menace donc personne : `null`, pas de fenêtre de
## réaction ouverte pour rien, pas de zone de menace.
func opportunity_weapon(combatant: Combatant) -> WeaponDef:
	for weapon in opportunity_weapons(combatant):
		if not weapon.is_unarmed() or not combatant.definition.is_monster:
			return weapon
	return null


## Ce qu'il peut utiliser pour une attaque d'opportunité (« one melee attack
## with a weapon or an Unarmed Strike ») : ses armes de corps à corps en
## main, puis la frappe à mains nues.
func opportunity_weapons(combatant: Combatant) -> Array[WeaponDef]:
	var found: Array[WeaponDef] = []
	for weapon in combatant.melee_weapons():
		if (
			combatant.held.has(weapon)
			and Hands.for_attack(self, combatant, weapon, AttackKind.MELEE, false).is_possible()
		):
			found.append(weapon)
	found.append(WeaponDef.unarmed_strike())
	return found


# --- Agripper et pousser ---------------------------------------------------------


## Agrippé (condition Grappled) ?
func is_grappled(combatant: Combatant) -> bool:
	return has_effect(combatant, Effect.GRAPPLED)


## Ceux qui agrippent `combatant`.
func grapplers_of(combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for effect in effects:
		if effect.target == combatant and effect.id == Effect.GRAPPLED:
			found.append(effect.source)
	return found


## Ceux que `combatant` agrippe : une main prise pour chacun (« One Grapple
## per Hand »).
func grappled_by(combatant: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for effect in effects:
		if effect.source == combatant and effect.id == Effect.GRAPPLED:
			found.append(effect.target)
	return found


## Mains libres : ni arme tenue, ni créature agrippée.
func free_hands(combatant: Combatant) -> int:
	return combatant.free_hands() - grappled_by(combatant).size()


## Fin de la prise de `grappler` sur `target`. Rien s'il ne l'agrippait pas.
func end_grapple(target: Combatant, grappler: Combatant, reason: StringName) -> Array[CombatEvent]:
	if not remove_effect_from(target, Effect.GRAPPLED, grappler):
		return []
	return [GrappleEndedEvent.new(target, grappler, reason)]


## Toutes les prises de `grappler` prennent fin.
func release_grapples_of(grappler: Combatant, reason: StringName) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for target in grappled_by(grappler):
		events.append_array(end_grapple(target, grappler, reason))
	return events


## Une prise prend fin quand la cible n'est plus à portée de son agrippeur
## (« if the distance between the Grappled target and the grappler exceeds
## the grapple's range » : 5 ft, une case).
func end_distant_grapples() -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for effect: Effect in effects.duplicate():
		if (
			effect.id == Effect.GRAPPLED
			and GridPathfinder.chebyshev(effect.source.position, effect.target.position) > 1
		):
			events.append_array(end_grapple(effect.target, effect.source, GrappleEndedEvent.DISTANCE))
	return events


## Case où Pousser repousse `target` (« push it 5 feet away ») : une case
## voisine de la sienne, plus loin de `pusher`, libre de décor et de
## créature. Décision de MJ : tout droit si possible, sinon la plus proche
## de cette direction (puis la plus haute, la plus à gauche). NO_CELL s'il
## n'y en a pas.
func push_cell(pusher: Combatant, target: Combatant) -> Vector2i:
	var direction := Vector2i(
		signi(target.position.x - pusher.position.x), signi(target.position.y - pusher.position.y)
	)
	var straight := target.position + direction
	var distance := GridPathfinder.chebyshev(pusher.position, target.position)
	var best := NO_CELL
	var best_score: Array[int] = []
	for offset in GridPathfinder.NEIGHBOUR_OFFSETS:
		var cell := target.position + offset
		if GridPathfinder.chebyshev(pusher.position, cell) <= distance:
			continue
		if not pathfinder.is_inside(cell) or pathfinder.is_blocked(cell) or combatant_at(cell) != null:
			continue
		var score: Array[int] = [(cell - straight).length_squared(), cell.y, cell.x]
		if best == NO_CELL or score < best_score:
			best = cell
			best_score = score
	return best


## Repousse `target` sur `cell` : un déplacement forcé, qui ne provoque pas
## d'attaque d'opportunité. Une prise désormais hors de portée prend fin.
func push(target: Combatant, cell: Vector2i) -> Array[CombatEvent]:
	var from := target.position
	target.position = cell
	var path: Array[Vector2i] = [cell]
	var moved := MovedEvent.new(target, from, path, false, true)
	moved.pushed = true
	var events: Array[CombatEvent] = [moved]
	events.append_array(end_distant_grapples())
	return events


## Met `target` à terre (Pousser), s'il ne l'est pas déjà.
func knock_prone(target: Combatant) -> Array[CombatEvent]:
	if has_effect(target, Effect.PRONE):
		return []
	return apply_effect(Effect.new(Effect.PRONE, target, target, Effect.Expiry.UNTIL_REMOVED))


## Jet de sauvegarde de `combatant` en Force ou en Dextérité contre `dc`,
## demandé par `source` (`cause` : Agripper, Pousser). `then` est la suite,
## selon la réussite : Callable(success: bool, dice: Dice) ->
## Array[CombatEvent]. C'est un test d20 : la Chance du Halfelin et
## l'Inspiration héroïque peuvent le suspendre. Inconscient, l'échec est
## automatique, sans jet.
func roll_saving_throw(
	combatant: Combatant,
	ability: Abilities.Ability,
	dc: int,
	cause: StringName,
	source: Combatant,
	dice: Dice,
	then: Callable
) -> Array[CombatEvent]:
	assert(
		ability == Abilities.Ability.STRENGTH or ability == Abilities.Ability.DEXTERITY,
		"Jet de sauvegarde non prévu : %d" % ability
	)
	if SavingThrows.auto_fails(combatant, ability):
		var failed: Array[CombatEvent] = [SavingThrowEvent.new(combatant, ability, null, 0, dc, false, cause, source)]
		failed.append_array(then.call(false, dice))
		return failed
	var bonus := SavingThrows.bonus(combatant, ability)
	var label := D20Test.STRENGTH_SAVE if ability == Abilities.Ability.STRENGTH else D20Test.DEXTERITY_SAVE
	var test := D20Test.new(
		combatant, D20Test.Kind.SAVING_THROW, label, SavingThrows.mode(self, combatant, ability), bonus, dc
	)
	test.finish = func(roll: D20Roll, next_dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= dc
		var event := SavingThrowEvent.new(combatant, ability, roll, bonus, dc, success, cause, source)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		events.append_array(then.call(success, next_dice))
		return events
	return roll_test(test, dice)


## Ennemis qui auraient droit à une attaque d'opportunité si `mover`
## suivait ce chemin, dans l'ordre où ils seraient sollicités. Sert aux
## prévisualisations et à l'IA : chacun peut encore décider de ne pas réagir.
func opportunity_attackers(mover: Combatant, path: Array[Vector2i]) -> Array[Combatant]:
	var found: Array[Combatant] = []
	var from := mover.position
	for cell in path:
		var reactor := _opportunity_reactor(mover, from, cell, found)
		while reactor != null:
			found.append(reactor)
			reactor = _opportunity_reactor(mover, from, cell, found)
		from = cell
	return found


## Premier ennemi qui peut faire une attaque d'opportunité si `mover` va de
## `from` à `next` (SRD « Opportunity Attacks ») : il le voit, il a encore
## sa réaction, et ce pas fait sortir `mover` de son allonge. Aucun si
## `mover` s'est désengagé. Une créature que `mover` agrippe le suit : il ne
## quitte pas son allonge.
func _opportunity_reactor(mover: Combatant, from: Vector2i, next: Vector2i, skip: Array[Combatant]) -> Combatant:
	var dragged := grappled_by(mover)
	for other in _opportunity_attackers_of(mover):
		if skip.has(other) or dragged.has(other):
			continue
		var weapon := opportunity_weapon(other)
		if _threatens(other, weapon, from) and not is_cell_within_reach(other, next, weapon):
			return other
	return null


## Ennemis qui pourraient faire une attaque d'opportunité contre `mover` :
## conscients, réaction disponible, une arme de corps à corps en main, et `mover`
## n'est ni caché d'eux ni désengagé.
func _opportunity_attackers_of(mover: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	if has_effect(mover, Effect.DISENGAGED):
		return found
	for other in combatants:
		if other.side == mover.side or other.is_down() or not other.reaction_available:
			continue
		if opportunity_weapon(other) == null or is_hidden_from(mover, other):
			continue
		found.append(other)
	return found


## `cell` est-elle dans l'allonge de `other`, et la voit-il ?
func _threatens(other: Combatant, weapon: WeaponDef, cell: Vector2i) -> bool:
	return is_cell_within_reach(other, cell, weapon) and line_of_sight.is_clear(other.position, cell)


## Zones de menace : pour chaque case que `mover` ne pourrait pas quitter
## sans risquer une attaque d'opportunité, les ennemis qui la menacent. Mêmes
## conditions que `_opportunity_reactor` ; le décor n'y figure pas.
func threat_cells(mover: Combatant) -> Dictionary[Vector2i, Array]:
	var threats: Dictionary[Vector2i, Array] = {}
	for other in _opportunity_attackers_of(mover):
		var weapon := opportunity_weapon(other)
		@warning_ignore("integer_division")
		var reach := maxi(weapon.reach_feet / FEET_PER_SQUARE, 1)
		for dx in range(-reach, reach + 1):
			for dy in range(-reach, reach + 1):
				var cell := other.position + Vector2i(dx, dy)
				if cell == other.position or not pathfinder.is_inside(cell) or pathfinder.is_blocked(cell):
					continue
				if not _threatens(other, weapon, cell):
					continue
				if not threats.has(cell):
					threats[cell] = []
				threats[cell].append(other)
	return threats


## Cases d'où `combatant` pourrait se cacher : hors de vue de tous ses
## ennemis conscients (la condition de `can_hide`), sans décor ni autre
## combattant. Sa propre case en fait partie si elle convient.
func hiding_cells(combatant: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in encounter.grid_size.x:
		for y in encounter.grid_size.y:
			var cell := Vector2i(x, y)
			if pathfinder.is_blocked(cell):
				continue
			var occupant := combatant_at(cell)
			if occupant != null and occupant != combatant:
				continue
			if is_out_of_sight_at(combatant, cell):
				cells.append(cell)
	return cells


func has_effect(combatant: Combatant, id: StringName) -> bool:
	for effect in effects:
		if effect.target == combatant and effect.id == id:
			return true
	return false


## Ajoute un effet. Un effet du même nom sur la même cible est remplacé :
## rejouer Esquiver repousse simplement sa fin. Seules les prises de deux
## agrippeurs différents se cumulent.
func add_effect(effect: Effect) -> void:
	if effect.id == Effect.GRAPPLED:
		remove_effect_from(effect.target, effect.id, effect.source)
	else:
		remove_effect(effect.target, effect.id)
	effects.append(effect)


## Effet de ce nom sur ce combattant, ou `null`.
func effect_on(combatant: Combatant, id: StringName) -> Effect:
	for effect in effects:
		if effect.target == combatant and effect.id == id:
			return effect
	return null


## Ce combattant a-t-il cet effet, venu de `source` ?
func has_effect_from(combatant: Combatant, id: StringName, source: Combatant) -> bool:
	for effect in effects:
		if effect.target == combatant and effect.id == id and effect.source == source:
			return true
	return false


## Retire cet effet s'il vient de `source`. Renvoie vrai s'il était présent.
func remove_effect_from(combatant: Combatant, id: StringName, source: Combatant) -> bool:
	for i in effects.size():
		if effects[i].target == combatant and effects[i].id == id and effects[i].source == source:
			effects.remove_at(i)
			return true
	return false


## Retire un effet. Renvoie vrai s'il était présent.
func remove_effect(combatant: Combatant, id: StringName) -> bool:
	for i in effects.size():
		if effects[i].target == combatant and effects[i].id == id:
			effects.remove_at(i)
			return true
	return false


## Effets en cours sur ce combattant, dans l'ordre où ils ont commencé.
func effects_on(combatant: Combatant) -> Array[StringName]:
	var ids: Array[StringName] = []
	for effect in effects:
		if effect.target == combatant:
			ids.append(effect.id)
	return ids


## Retire les effets dont `source` fixe la fin à ce moment-là.
func _expire_effects(source: Combatant, expiry: Effect.Expiry) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var kept: Array[Effect] = []
	for effect in effects:
		if effect.source == source and effect.expiry == expiry:
			events.append(EffectEndedEvent.new(effect.target, effect.id))
		else:
			kept.append(effect)
	effects = kept
	return events


## Termine le combat si un camp n'a plus personne en lice. Un combattant
## mourant y est encore : ses jets contre la mort peuvent le relever. Un
## mort ou un stabilisé n'y est plus : sans allié pour le soigner, un
## stabilisé ne se relèvera pas pendant le combat.
##
## Après une victoire, les personnages restés à terre se relèvent à 1 PV
## (voir CombatantRecoveredEvent).
func check_end() -> Array[CombatEvent]:
	if is_over:
		return []
	# Un compagnon mort : l'aventure s'arrête (décision de MJ, voir
	# docs/rules-deviations.md).
	for member in party():
		if member.is_dead:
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
		if not member.is_stable and not member.knocked_out:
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
	# Un personnage stabilisé regagne 1 PV au bout de 1d4 heures.
	for member in party():
		if member.is_stable and member.hp <= 0:
			var hours := current_dice.roll_die(4) if current_dice != null else 1
			member.heal(1)
			events.append(CombatantRecoveredEvent.new(member, hours))
	events.append_array(_end(Combatant.Side.PLAYER))
	return events


func _end(side: Combatant.Side) -> Array[CombatEvent]:
	is_over = true
	winner = side
	return [CombatEndedEvent.new(winner)]


func _reset_turn_budget() -> void:
	movement_left = speed_in_squares(active())
	action_used = false
	bonus_action_used = false
	light_attack_weapon = null
	light_attack_thrown = false
	object_interaction_used = false
