## Se cacher et trouver (SRD « Hide », « Search », Perception passive) :
## qui est caché, de qui, où l'on peut se cacher, et les règles de MJ qui
## révèlent un caché (docs/rules-deviations.md). Règles pures sur l'état
## du combat.
class_name Stealth
extends RefCounted

## DD de l'action Se cacher (SRD « Hide »).
const HIDE_DC := 15


## Caché (action Se cacher réussie, pas encore trouvé) ?
static func is_hidden(state: CombatState, combatant: Combatant) -> bool:
	return Effects.has_effect(state, combatant, Effect.HIDDEN)


## `target` est-il caché de `observer` ? On ne se cache que de ses ennemis.
static func is_hidden_from(state: CombatState, target: Combatant, observer: Combatant) -> bool:
	return target.side != observer.side and is_hidden(state, target)


## DD pour trouver un combattant caché : le total de son jet de Discrétion.
static func hide_dc(state: CombatState, combatant: Combatant) -> int:
	for effect in state.effects:
		if effect.target == combatant and effect.id == Effect.HIDDEN:
			return effect.value
	return 0


## Ennemis vivants cachés de `observer`.
static func hidden_enemies_of(state: CombatState, observer: Combatant) -> Array[Combatant]:
	var hidden: Array[Combatant] = []
	for enemy in state.living_enemies_of(observer):
		if is_hidden(state, enemy):
			hidden.append(enemy)
	return hidden


## Peut-il se cacher ici ? Il faut être hors de la ligne de vue de tout
## ennemi conscient. Sur notre grille, un obstacle qui coupe la vue est un
## abri total : la condition d'abri est remplie du même coup.
static func can_hide(state: CombatState, combatant: Combatant) -> bool:
	return is_out_of_sight_at(state, combatant, combatant.position)


## Cette case est-elle hors de la ligne de vue de tous les ennemis
## conscients de `combatant` ?
static func is_out_of_sight_at(state: CombatState, combatant: Combatant, cell: Vector2i) -> bool:
	for enemy in state.living_enemies_of(combatant):
		if not enemy.is_down() and sees_cell_of(state, enemy, combatant, cell):
			return false
	return true


## Ennemis conscients qui voient `combatant` là où il est : ceux qui
## l'empêchent de se cacher, et contre qui Esquiver joue.
static func enemies_seeing(state: CombatState, combatant: Combatant) -> Array[Combatant]:
	var seeing: Array[Combatant] = []
	for enemy in state.living_enemies_of(combatant):
		if not enemy.is_down() and sees_cell_of(state, enemy, combatant, combatant.position):
			seeing.append(enemy)
	return seeing


## `observer` a-t-il une vue dégagée sur `hider` s'il était en `cell` ? Les
## obstacles cachent tout le monde. Discrétion naturelle du Halfelin : une
## créature vivante d'au moins une taille de plus que lui le cache aussi.
static func sees_cell_of(state: CombatState, observer: Combatant, hider: Combatant, cell: Vector2i) -> bool:
	if not state.line_of_sight.is_clear(observer.position, cell):
		return false
	if not hider.definition.has_trait(CharacterDef.NATURALLY_STEALTHY):
		return true
	var screens: Array[Vector2i] = []
	for combatant in state.combatants:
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
static func roll_hide(state: CombatState, combatant: Combatant, dice: Dice, bonus_action: bool) -> Array[CombatEvent]:
	var bonus := combatant.definition.skill_bonus(CharacterDef.STEALTH)
	# Une armure lourde ou intermédiaire peut gêner la Discrétion.
	var armor := combatant.definition.armor
	var hindered := armor != null and armor.stealth_disadvantage
	var mode := Dice.RollMode.DISADVANTAGE if hindered else Dice.RollMode.NORMAL
	var test := D20Test.new(combatant, D20Test.Kind.ABILITY_CHECK, D20Test.STEALTH, mode, bonus, HIDE_DC)
	test.finish = func(roll: D20Roll, _dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= HIDE_DC
		var event := HideAttemptedEvent.new(combatant, roll.natural, bonus, success, bonus_action)
		event.lucky = roll.luck_rerolls > 0
		if success:
			Effects.add_effect(
				state, Effect.new(Effect.HIDDEN, combatant, combatant, Effect.Expiry.UNTIL_REMOVED, event.total)
			)
		return [event]
	return state.roll_test(test, dice)


## Le combattant n'est plus caché. Renvoie l'événement, ou rien s'il ne
## l'était pas. `observer` : l'ennemi qui l'a trouvé, s'il y en a un.
static func reveal(
	state: CombatState, combatant: Combatant, reason: StringName, observer: Combatant = null
) -> Array[CombatEvent]:
	if not Effects.remove_effect(state, combatant, Effect.HIDDEN):
		return []
	return [RevealedEvent.new(combatant, combatant.position, reason, observer)]


## Perception passive (SRD « Passive Perception ») : 10 + bonus de Sagesse
## (Perception). Aucun effet du jeu ne donne l'avantage ou le désavantage
## en Perception : pas de +5 ni de -5 pour l'instant.
static func passive_perception(combatant: Combatant) -> int:
	return 10 + combatant.definition.skill_bonus(CharacterDef.PERCEPTION)


## Règle de MJ (docs/rules-deviations.md) : un caché est trouvé dès qu'un
## ennemi conscient a une vue dégagée sur lui, sauf `skip`, le caché dont
## le tour est en cours (il peut encore sortir de sa cachette et frapper).
## Vérifié à la fin de chaque déplacement et à chaque changement de tour.
static func reveal_exposed(state: CombatState, skip: Combatant = null) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for hidden in state.combatants:
		if hidden == skip or hidden.is_dead or not is_hidden(state, hidden):
			continue
		for enemy in state.living_enemies_of(hidden):
			if not enemy.is_down() and sees_cell_of(state, enemy, hidden, hidden.position):
				events.append_array(reveal(state, hidden, RevealedEvent.SEEN, enemy))
				break
	return events


## Règle de MJ : un ennemi conscient qui voit la case où passe le caché, et
## dont la Perception passive atteint le total de sa Discrétion, le
## remarque. `null` si personne ne le remarque.
static func noticer(state: CombatState, hidden: Combatant, cell: Vector2i) -> Combatant:
	for enemy in state.living_enemies_of(hidden):
		if (
			not enemy.is_down()
			and sees_cell_of(state, enemy, hidden, cell)
			and passive_perception(enemy) >= hide_dc(state, hidden)
		):
			return enemy
	return null


## Cases d'où `combatant` pourrait se cacher : hors de vue de tous ses
## ennemis conscients (la condition de `can_hide`), sans décor ni autre
## combattant. Sa propre case en fait partie si elle convient.
static func hiding_cells(state: CombatState, combatant: Combatant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in state.encounter.grid_size.x:
		for y in state.encounter.grid_size.y:
			var cell := Vector2i(x, y)
			if state.pathfinder.is_blocked(cell):
				continue
			var occupant := state.combatant_at(cell)
			if occupant != null and occupant != combatant:
				continue
			if is_out_of_sight_at(state, combatant, cell):
				cells.append(cell)
	return cells
