## IA de combat : choisit une action à la fois, d'après l'état du moment.
##
## Elle renvoie des actions ordinaires, validées et exécutées comme celles
## du joueur : l'IA ne triche pas sur les règles. Le contrôleur la rappelle
## après chaque action, jusqu'à ce qu'elle finisse son tour. Chaque action
## consomme quelque chose (action, action bonus, déplacement) : le tour se
## termine toujours.
##
## Le Guerrier joué par l'IA (mode démo, tests) prend Second Wind à la
## moitié de ses PV. Un lanceur de sorts soigne, se renforce et lance ses
## sorts selon SpellTactics, avant de prendre ses armes.
##
## Face à un groupe, chacun vise le personnage debout qu'il peut attaquer
## ce tour-ci, le plus proche en longueur de chemin. Un personnage à terre
## n'est visé que si aucun autre n'est à portée ce tour-ci.
##
## Tactique du Gobelin, dans l'ordre :
## 1. Hors de vue, il se cache d'abord (Nimble Escape) : son attaque aura
##    l'avantage, et +1d4 dégâts.
## 2. Il attaque : à l'arc de loin, au cimeterre au contact, au contact
##    toujours contre un Guerrier inconscient (coup critique assuré). S'il
##    ne peut pas attaquer d'où il est, il va sur la meilleure case.
## 3. Au contact d'un ennemi, il se désengage avant de reculer.
## 4. Il recule à l'abri d'un obstacle, puis s'y cache s'il le peut encore.
##
## Les racoleurs de la presse frappent pour assommer (`EncounterDef.lethal`) :
## ils ne s'en prennent pas à un personnage déjà à terre.
##
## Le Sbire lance ses dagues de loin, mais garde la dernière pour le
## contact. Après son attaque, il ramasse une dague à portée de main.
##
## Les armes : celles qu'il peut avoir en main pour attaquer ce tour-ci,
## gestes compris (sortir, ranger, ramasser : voir Hands).
##
## Mains nues : toute créature peut frapper, agripper ou pousser, mais l'IA
## ne le fait jamais (décision du commanditaire : un gobelin cherche à tuer
## son adversaire), ni en attaque d'opportunité. Agrippé, un gobelin frappe
## celui qui l'agrippe (sans désavantage) ; s'il ne le peut pas, il se
## libère.
class_name EnemyAI
extends RefCounted

## Garde-fou du contrôleur : nombre maximal d'actions dans un tour.
const MAX_ACTIONS_PER_TURN := 20


## Prochaine action de `actor`, dont c'est le tour.
static func next_action(state: CombatState, actor: Combatant) -> Action:
	var end_turn := EndTurnAction.new(actor)
	# Inconscient ou paralysé : il ne peut rien faire.
	if actor.is_helpless():
		return end_turn
	var stand_up := StandUpAction.new(actor)
	if stand_up.validate(state).is_empty():
		return stand_up

	# Renvoyé par un Clerc : il s'éloigne de lui autant qu'il peut, et c'est
	# tout ce qu'il peut faire.
	if Effects.has_effect(state, actor, Effect.TURNED):
		var flee := _flee_step(state, actor)
		return flee if flee != null else end_turn

	# À la moitié de ses PV ou moins : Second Wind (action bonus).
	var second_wind := SecondWindAction.new(actor)
	if actor.hp * 2 <= actor.definition.max_hp and second_wind.validate(state).is_empty():
		return second_wind

	var healing := SpellTactics.healing_step(state, actor)
	if healing != null:
		return healing

	var turn_undead := SpellTactics.turn_undead_step(state, actor)
	if turn_undead != null:
		return turn_undead

	var first_aid := _first_aid_step(state, actor)
	if first_aid != null:
		return first_aid

	var wake := _wake_step(state, actor)
	if wake != null:
		return wake

	var grappled := _grappled_step(state, actor)
	if grappled != null:
		return grappled

	var target := _choose_target(state, actor)
	if target == null:
		# Tous ses ennemis sont cachés : il les cherche.
		var search := SearchAction.new(actor)
		return search if search.validate(state).is_empty() else end_turn

	var buff := SpellTactics.buff_step(state, actor)
	if buff != null:
		return buff
	if not state.action_used and not target.is_down():
		var hide := HideAction.new(actor, true)
		if hide.validate(state).is_empty():
			return hide
	if not state.action_used:
		var spell := SpellTactics.attack_step(state, actor, target, _can_reach_melee(state, actor, target))
		if spell != null:
			return spell
		var attack := _attack_step(state, actor, target)
		if attack != null:
			return attack
	var surge := _surge_step(state, actor, target)
	if surge != null:
		return surge
	var off_hand := _off_hand_step(state, actor, target)
	if off_hand != null:
		return off_hand
	var pick_up := _pick_up_step(state, actor)
	if pick_up != null:
		return pick_up
	var bonus := _bonus_step(state, actor)
	if bonus != null:
		return bonus
	var retreat := _retreat_step(state, actor)
	if retreat != null:
		return retreat
	return end_turn


## Réponse de l'IA à la décision en attente : chaque fenêtre la donne
## (PendingDecision.ai_answer). Elle saisit l'occasion d'une attaque
## d'opportunité, met à terre plutôt que repousser, relance un 1 (Chance du
## Halfelin) et un d20 raté (Inspiration héroïque), garde le meilleur jet de
## Savage Attacker, laisse l'ordre d'initiative tel quel et, avec Alert,
## laisse passer devant elle le premier allié qui jouait après elle.
static func decide(state: CombatState) -> Action:
	return state.pending.ai_answer(state)


## Fougue : son action prise, il la reprend pour frapper encore si son
## ennemi tient debout et qu'il peut l'atteindre. `null` sinon.
static func _surge_step(state: CombatState, actor: Combatant, target: Combatant) -> Action:
	var surge := ActionSurgeAction.new(actor)
	if target.is_down() or not surge.validate(state).is_empty():
		return null
	var reachable := _can_reach_melee(state, actor, target) or _weapon_here(state, actor, target) != null
	return surge if reachable else null


# --- Agrippé -------------------------------------------------------------------


## Agrippé : il frappe celui qui l'agrippe s'il le peut d'ici, sinon il se
## libère. `null` s'il n'est pas agrippé ou a déjà pris son action.
static func _grappled_step(state: CombatState, actor: Combatant) -> Action:
	if state.action_used or not Grappling.is_grappled(state, actor):
		return null
	for grappler in Grappling.grapplers_of(state, actor):
		var weapon := _weapon_here(state, actor, grappler)
		if weapon != null:
			return AttackAction.new(actor, grappler, weapon)
	var escape := EscapeGrappleAction.new(actor)
	return escape if escape.validate(state).is_empty() else null


# --- Attaquer ------------------------------------------------------------------


## Attaque d'ici si possible, sinon déplacement vers la meilleure case
## d'attaque, sinon approche. `null` s'il n'y a rien à faire.
static func _attack_step(state: CombatState, actor: Combatant, target: Combatant) -> Action:
	# Contre un combattant inconscient (ou sans arme à distance), on va au
	# contact si on le peut ce tour-ci, plutôt que de tirer de loin.
	var wants_melee := target.is_down() or _ranged_weapon(state, actor) == null
	if wants_melee and state.movement_left > 0 and GridPathfinder.chebyshev(actor.cell, target.cell) > 1:
		var melee_cell := _best_attack_cell(state, actor, target, Movement.reachable_cells(state))
		if melee_cell != CombatState.NO_CELL and GridPathfinder.chebyshev(melee_cell, target.cell) <= 1:
			return MoveAction.new(actor, melee_cell)
	var weapon := _weapon_here(state, actor, target)
	if weapon != null:
		return AttackAction.new(actor, target, weapon)
	if state.movement_left <= 0:
		return null
	var cell := _best_attack_cell(state, actor, target, Movement.reachable_cells(state))
	if cell == CombatState.NO_CELL:
		cell = _approach_cell(state, actor, target)
	if cell == CombatState.NO_CELL:
		return null
	return MoveAction.new(actor, cell)


## Peut-il frapper `target` au contact ce tour-ci, d'ici ou après un
## déplacement ?
static func _can_reach_melee(state: CombatState, actor: Combatant, target: Combatant) -> bool:
	if _melee_weapon(state, actor) == null:
		return false
	if GridPathfinder.chebyshev(actor.cell, target.cell) <= 1:
		return true
	for cell: Vector2i in Movement.reachable_cells(state):
		if GridPathfinder.chebyshev(cell, target.cell) <= 1:
			return true
	return false


## Arme pour attaquer `target` sans bouger : au contact, l'arme de corps à
## corps ; de loin, une arme à distance. `null` si aucune attaque n'est
## possible d'ici.
static func _weapon_here(state: CombatState, actor: Combatant, target: Combatant) -> WeaponDef:
	var candidates: Array[WeaponDef] = []
	if GridPathfinder.chebyshev(actor.cell, target.cell) <= 1:
		candidates = [_melee_weapon(state, actor), _ranged_weapon(state, actor)]
	else:
		candidates = [_ranged_weapon(state, actor), _melee_weapon(state, actor)]
	for weapon in candidates:
		if weapon != null and AttackAction.new(actor, target, weapon).validate(state).is_empty():
			return weapon
	return null


## Arme à distance utilisable ce tour-ci (arc et flèches, javelots), ou
## `null`. On ne lance pas le dernier exemplaire de son arme de corps à
## corps (la dernière dague du Sbire) : sans elle, il n'aurait plus de quoi
## frapper.
static func _ranged_weapon(state: CombatState, actor: Combatant) -> WeaponDef:
	for weapon in actor.weapons():
		if not weapon.has_range():
			continue
		if weapon.has_property(WeaponDef.AMMUNITION) and actor.quantity(weapon) <= 0:
			continue
		if (
			weapon.has_property(WeaponDef.THROWN)
			and Inventory.carried(actor, weapon) == 1
			and _melee_weapon(state, actor) == weapon
		):
			continue
		if _can_wield(state, actor, weapon, Targeting.AttackKind.RANGED):
			return weapon
	return null


## Première arme de corps à corps qu'il peut avoir en main pour attaquer ce
## tour-ci, ou `null`.
static func _melee_weapon(state: CombatState, actor: Combatant) -> WeaponDef:
	for weapon in actor.weapons():
		if weapon.kind == WeaponDef.Kind.MELEE and _can_wield(state, actor, weapon, Targeting.AttackKind.MELEE):
			return weapon
	return null


## Peut-il avoir `weapon` en main pour une attaque de l'action Attaque, avec
## les gestes permis ce tour-ci ?
static func _can_wield(state: CombatState, actor: Combatant, weapon: WeaponDef, kind: Targeting.AttackKind) -> bool:
	return Hands.for_attack(state, actor, weapon, kind, true).is_possible()


## Meilleure case parmi `reachable` (case → coût) pour attaquer `target`,
## ou CombatState.NO_CELL. Critères, dans l'ordre :
## 1. le type d'attaque voulu : au contact contre une cible inconsciente ou
##    sans arme à distance, de loin sinon ;
## 2. pas d'attaque d'opportunité en chemin ;
## 3. tir à portée normale (pas de désavantage) ;
## 4. un abri reste atteignable après l'attaque ;
## 5. un abri partiel (muret, créature) contre la riposte de la cible ;
## 6. le chemin le plus court, puis la case la plus haute et la plus à gauche
##    (choix reproductible).
static func _best_attack_cell(
	state: CombatState, actor: Combatant, target: Combatant, reachable: Dictionary[Vector2i, int]
) -> Vector2i:
	var melee := _melee_weapon(state, actor)
	var ranged := _ranged_weapon(state, actor)
	var wants_melee := target.is_down() or ranged == null
	var best := CombatState.NO_CELL
	var best_score: Array[int] = []
	for cell: Vector2i in reachable:
		var can_melee := melee != null and GridPathfinder.chebyshev(cell, target.cell) <= 1
		var can_shoot := ranged != null and _can_shoot_from(state, actor, target, ranged, cell)
		if not can_melee and not can_shoot:
			continue
		var cost: int = reachable[cell]
		var preferred := can_melee if wants_melee else can_shoot
		var distance := Targeting.cell_distance_feet(cell, target.cell)
		var long_range := not preferred or (not wants_melee and distance > ranged.range_normal_feet)
		var score: Array[int] = [
			0 if preferred else 1,
			1 if _provokes(state, actor, Movement.find_path(state, actor, cell)) else 0,
			1 if long_range else 0,
			0 if _has_cover_within(state, actor, cell, state.movement_left - cost) else 1,
			0 if Cover.cover_between(state, target, target.cell, actor, cell) > 0 else 1,
			cost,
			cell.y,
			cell.x,
		]
		# Note GDScript : deux tableaux se comparent élément par élément,
		# comme des tuples : le premier critère qui diffère décide.
		if best == CombatState.NO_CELL or score < best_score:
			best = cell
			best_score = score
	return best


## Peut-on tirer sur `target` depuis `cell` sans désavantage de contact ?
## Ligne de vue, portée longue, et aucun ennemi conscient au contact.
static func _can_shoot_from(
	state: CombatState, actor: Combatant, target: Combatant, weapon: WeaponDef, cell: Vector2i
) -> bool:
	if not state.line_of_sight.is_clear(cell, target.cell):
		return false
	if Targeting.cell_distance_feet(cell, target.cell) > weapon.range_long_feet:
		return false
	for enemy in state.living_enemies_of(actor):
		if not enemy.is_down() and GridPathfinder.chebyshev(cell, enemy.cell) <= 1:
			return false
	return true


## Trop loin pour attaquer ce tour : on avance le long du chemin vers la
## case d'attaque la plus proche (en longueur de chemin), au plus loin que
## permet le déplacement.
static func _approach_cell(state: CombatState, actor: Combatant, target: Combatant) -> Vector2i:
	var grid := state.encounter.grid_size
	var all_cells := Movement.reachable_from(state, actor, actor.cell, GridPathfinder.DIFFICULT_COST * grid.x * grid.y)
	var goal := _best_attack_cell(state, actor, target, all_cells)
	if goal == CombatState.NO_CELL:
		return CombatState.NO_CELL
	var path := Movement.find_path(state, actor, goal)
	# Aussi loin que le déplacement le permet (le terrain difficile coûte
	# double)...
	var stop := -1
	var spent := 0
	var difficult := Movement.creature_difficult_cells(state, actor)
	for i in path.size():
		spent += state.pathfinder.step_cost(path[i], difficult, Movement.step_surcharge(state, actor))
		if spent > state.movement_left:
			break
		stop = i
	# ... mais pas dans la case d'un allié qu'on traverse : un peu avant.
	var pass_through := Movement.pass_through_cells(state, actor)
	while stop >= 0 and pass_through.has(path[stop]):
		stop -= 1
	return path[stop] if stop >= 0 else CombatState.NO_CELL


# --- Premiers soins -----------------------------------------------------------------


## Un personnage (pas un monstre) stabilise un allié mourant à un échec de
## la mort (action Aider) : au contact, il le fait ; sinon, il va à son
## contact s'il peut l'atteindre ce tour-ci. `null` sinon. Plus tôt, mieux
## vaut se battre : une victoire relève de toute façon les personnages à
## terre (voir CombatState.check_end).
static func _first_aid_step(state: CombatState, actor: Combatant) -> Action:
	if actor.definition.monster or state.action_used:
		return null
	for ally in state.combatants:
		if ally.side != actor.side or ally == actor or not ally.is_dying():
			continue
		# Pendant le combat, seulement au bord de la mort ; après, toujours.
		if not state.aftermath and ally.death_save_failures < HitPoints.DEATH_SAVES_NEEDED - 1:
			continue
		var help := HelpAction.new(actor, ally)
		if help.validate(state).is_empty():
			return help
		var move := _move_next_to(state, actor, ally)
		if move != null:
			return move
	return null


## Un allié engourdi ou endormi par Sommeil : au contact, le monstre le
## secoue (WakeAction) ; sinon, s'il n'est pas lui-même au contact d'un
## ennemi, il va à son contact s'il peut l'atteindre ce tour-ci. `null`
## sinon. Un dormeur est hors de combat jusqu'à la fin du sort : le
## réveiller vaut mieux qu'un coup.
static func _wake_step(state: CombatState, actor: Combatant) -> Action:
	if state.action_used or Conditions.is_incapacitated(state, actor):
		return null
	var sleepers: Array[Combatant] = []
	for ally in state.combatants:
		if ally.side == actor.side and ally != actor and not ally.dead and SleepSpell.is_under(state, ally):
			var wake := WakeAction.new(actor, ally)
			if wake.validate(state).is_empty():
				return wake
			sleepers.append(ally)
	if _is_threatened(state, actor):
		return null
	for sleeper in sleepers:
		var move := _move_next_to(state, actor, sleeper)
		if move != null:
			return move
	return null


## Renvoyé : la case atteignable la plus éloignée du Clerc qui l'a renvoyé
## (puis la moins chère, puis la première en lisant le plateau) ; `null` si
## aucune ne l'éloigne davantage.
static func _flee_step(state: CombatState, actor: Combatant) -> Action:
	var cleric := Effects.effect_on(state, actor, Effect.TURNED).source
	var reachable := Movement.reachable_cells(state)
	var best := CombatState.NO_CELL
	var best_score: Array[int] = []
	var here := GridPathfinder.chebyshev(actor.cell, cleric.cell)
	for cell: Vector2i in reachable:
		var away := GridPathfinder.chebyshev(cell, cleric.cell)
		if away <= here:
			continue
		var score: Array[int] = [-away, reachable[cell], cell.y, cell.x]
		if best == CombatState.NO_CELL or score < best_score:
			best = cell
			best_score = score
	if best == CombatState.NO_CELL:
		return null
	return MoveAction.new(actor, best)


## Déplacement le moins cher jusqu'au contact de `ally`, s'il est atteignable
## ce tour-ci ; `null` sinon.
static func _move_next_to(state: CombatState, actor: Combatant, ally: Combatant) -> MoveAction:
	var best := CombatState.NO_CELL
	var best_cost := 0
	var reachable := Movement.reachable_cells(state)
	for cell: Vector2i in reachable:
		if (
			GridPathfinder.chebyshev(cell, ally.cell) <= 1
			and (best == CombatState.NO_CELL or reachable[cell] < best_cost)
		):
			best = cell
			best_cost = reachable[cell]
	if best == CombatState.NO_CELL:
		return null
	return MoveAction.new(actor, best)


# --- Action bonus et repli -------------------------------------------------------


## Après l'action Attaque avec une arme Légère : l'attaque de la main libre
## sur la même cible, avec la première autre arme Légère possible.
static func _off_hand_step(state: CombatState, actor: Combatant, target: Combatant) -> Action:
	if not AttackAction.is_off_hand_open(state) or target.dead:
		return null
	for weapon in actor.weapons():
		var attack := AttackAction.new(actor, target, weapon)
		attack.off_hand = true
		if attack.validate(state).is_empty():
			return attack
	return null


## Après l'attaque, l'interaction gratuite : ramasser une arme à portée de
## main dont il n'a plus aucun exemplaire, ou une arme qu'il lance dont il
## n'a plus de réserve (les dagues du Sbire), ou un objet à lui qu'il a
## lâché. `null` sinon. Choix d'IA : il ne ramasse que ce qu'il a déjà.
static func _pick_up_step(state: CombatState, actor: Combatant) -> Action:
	if not state.action_used or state.object_interaction_used or Grappling.free_hands(state, actor) <= 0:
		return null
	for ground_item in GroundItems.items_in_reach(state, actor):
		var own := actor.item_by_id(ground_item.item.id)
		if own == null:
			continue
		if Inventory.carried(actor, own) == 0 or (Inventory.stacks(actor, own) and Inventory.stowed(actor, own) == 0):
			var pick_up := InteractAction.pick_up(actor, own.id, ground_item.cell)
			if pick_up.validate(state).is_empty():
				return pick_up
	return null


## Action bonus après l'attaque : se cacher si on est hors de vue, sinon se
## désengager avant de reculer quand un ennemi peut frapper au passage.
static func _bonus_step(state: CombatState, actor: Combatant) -> Action:
	if state.bonus_action_used or not _has_conscious_enemy(state, actor):
		return null
	var hide := HideAction.new(actor, true)
	if hide.validate(state).is_empty():
		return hide
	if (
		state.action_used
		and state.movement_left > 0
		and _is_threatened(state, actor)
		and _has_cover_within(state, actor, actor.cell, state.movement_left)
	):
		var disengage := StandardAction.new(actor, StandardAction.DISENGAGE, true)
		if disengage.validate(state).is_empty():
			return disengage
	return null


## Après l'attaque : se mettre hors de vue derrière un obstacle, sans
## provoquer d'attaque d'opportunité. `null` si on y est déjà ou si aucun
## abri n'est atteignable.
static func _retreat_step(state: CombatState, actor: Combatant) -> Action:
	if not state.action_used or state.movement_left <= 0:
		return null
	if not _has_conscious_enemy(state, actor) or Stealth.is_out_of_sight_at(state, actor, actor.cell):
		return null
	var reachable := Movement.reachable_cells(state)
	var best := CombatState.NO_CELL
	var best_score: Array[int] = []
	for cell: Vector2i in reachable:
		if not Stealth.is_out_of_sight_at(state, actor, cell):
			continue
		if _provokes(state, actor, Movement.find_path(state, actor, cell)):
			continue
		var score: Array[int] = [reachable[cell], cell.y, cell.x]
		if best == CombatState.NO_CELL or score < best_score:
			best = cell
			best_score = score
	if best == CombatState.NO_CELL:
		return null
	return MoveAction.new(actor, best)


# --- Outils ----------------------------------------------------------------------


## Ennemi à viser parmi ceux qu'on ne sait pas cachés, `null` s'il n'y en a
## pas. Critères, dans l'ordre :
## 1. un ennemi debout qu'on peut attaquer ce tour-ci ; à défaut un ennemi à
##    terre qu'on peut attaquer ; à défaut, un ennemi debout ;
## 2. le plus proche en longueur de chemin ;
## 3. le moins de PV, puis l'ordre des combattants (choix reproductible).
## Qui frappe pour assommer (la presse) ne vise jamais un ennemi à terre.
static func _choose_target(state: CombatState, actor: Combatant) -> Combatant:
	var reachable := Movement.reachable_from(state, actor, actor.cell, state.movement_left)
	var everywhere := Movement.reachable_from(
		state, actor, actor.cell, state.encounter.grid_size.x * state.encounter.grid_size.y
	)
	var best: Combatant = null
	var best_score: Array[int] = []
	for enemy in state.living_enemies_of(actor):
		if Stealth.is_hidden_from(state, enemy, actor):
			continue
		# Qui frappe pour assommer laisse en paix un ennemi déjà à terre ;
		# charmé, on n'attaque pas son charmeur.
		if (enemy.is_down() and not actor.lethal) or Conditions.is_charmed_by(state, actor, enemy):
			continue
		var attackable := _can_attack_this_turn(state, actor, enemy, reachable)
		var tier := 0 if attackable else 2
		if enemy.is_down():
			tier += 1
		var score: Array[int] = [
			tier, _path_length_to(actor, enemy, everywhere), enemy.hp, state.combatants.find(enemy)
		]
		if best == null or score < best_score:
			best = enemy
			best_score = score
	return best


## Peut-on attaquer `target` ce tour-ci, d'ici ou après s'être déplacé vers
## une case de `reachable` ?
static func _can_attack_this_turn(
	state: CombatState, actor: Combatant, target: Combatant, reachable: Dictionary[Vector2i, int]
) -> bool:
	if _weapon_here(state, actor, target) != null:
		return true
	var melee := _melee_weapon(state, actor)
	var ranged := _ranged_weapon(state, actor)
	for cell: Vector2i in reachable:
		if melee != null and GridPathfinder.chebyshev(cell, target.cell) <= 1:
			return true
		if ranged != null and _can_shoot_from(state, actor, target, ranged, cell):
			return true
	return false


## Nombre de cases à parcourir pour arriver au contact de `target`, d'après
## `everywhere` (case → coût, sans limite de déplacement). Très grand si on
## ne peut pas l'atteindre.
static func _path_length_to(actor: Combatant, target: Combatant, everywhere: Dictionary[Vector2i, int]) -> int:
	if GridPathfinder.chebyshev(actor.cell, target.cell) <= 1:
		return 0
	var shortest := 1 << 30
	for cell: Vector2i in everywhere:
		if GridPathfinder.chebyshev(cell, target.cell) <= 1:
			shortest = mini(shortest, everywhere[cell])
	return shortest


static func _has_conscious_enemy(state: CombatState, actor: Combatant) -> bool:
	for enemy in state.living_enemies_of(actor):
		if not enemy.is_down():
			return true
	return false


## Un ennemi peut-il faire une attaque d'opportunité si `actor` s'éloigne ?
static func _is_threatened(state: CombatState, actor: Combatant) -> bool:
	for enemy in state.living_enemies_of(actor):
		var weapon := OpportunityAttacks.opportunity_weapon(state, enemy)
		if (
			weapon != null
			and enemy.reaction_available
			and Targeting.can_see(state, enemy, actor)
			and Targeting.is_cell_within_reach(enemy, actor.cell, weapon)
		):
			return true
	return false


## Ce chemin fait-il sortir `actor` de l'allonge d'un ennemi capable de
## réagir ? Jamais après Se désengager.
static func _provokes(state: CombatState, actor: Combatant, path: Array[Vector2i]) -> bool:
	return not OpportunityAttacks.opportunity_attackers(state, actor, path).is_empty()


## Un abri (case hors de vue de tout ennemi conscient) est-il atteignable
## depuis `from` avec `budget` cases de déplacement ?
static func _has_cover_within(state: CombatState, actor: Combatant, from: Vector2i, budget: int) -> bool:
	if Stealth.is_out_of_sight_at(state, actor, from):
		return true
	if budget <= 0:
		return false
	for cell: Vector2i in Movement.reachable_from(state, actor, from, budget):
		if Stealth.is_out_of_sight_at(state, actor, cell):
			return true
	return false
