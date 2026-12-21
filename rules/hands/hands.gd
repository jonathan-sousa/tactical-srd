## Les mains d'un combattant : ce qu'il tient, ce qu'il doit sortir, ranger
## ou ramasser pour attaquer, et ce que ces gestes coûtent (SRD 5.2.1).
##
## - Deux mains. Une arme à Deux mains se tient d'une main, mais il faut les
##   deux pour attaquer avec (« requires two hands when you attack with
##   it »). Un arc aussi.
## - Action Attaque : sortir ou ranger une arme pendant l'attaque (« You can
##   either equip or unequip one weapon when you make an attack as part of
##   this action »). Sortir comprend ramasser (« picking it up »).
## - Une interaction gratuite par tour, pendant son déplacement ou son
##   action ; la deuxième demande l'action Utiliser (InteractAction).
## - Arme lancée : on la sort pendant l'attaque (« you can draw that weapon
##   as part of the attack »), d'une main libre.
## - Une attaque d'opportunité ou l'attaque de la main libre (action bonus)
##   ne font pas partie de l'action Attaque : seule l'interaction gratuite
##   peut aider, et seulement pendant son propre tour.
## - Une créature agrippée occupe une main (« One Grapple per Hand ») ; la
##   frappe à mains nues, elle, n'en demande aucune, pas plus qu'une arme
##   naturelle (WeaponDef.natural, une morsure).
## - Un bouclier occupe une main tout le combat : on ne l'ôte qu'avec
##   l'action Utiliser (« Don or Doff: Utilize Action »), ce que le jeu ne
##   propose pas (Combatant.hand_count).
class_name Hands
extends RefCounted

const COUNT := 2


## Gestes nécessaires pour attaquer avec `weapon` (attaque de type `kind`).
## `in_attack_action` : un geste est permis pendant l'attaque. `busy` :
## arme qui a déjà frappé ce tour (main libre) ; l'exemplaire tenu ne
## compte pas.
static func for_attack(
	state: CombatState,
	actor: Combatant,
	weapon: WeaponDef,
	kind: Targeting.AttackKind,
	in_attack_action: bool,
	busy: WeaponDef = null,
) -> HandsPlan:
	var plan := HandsPlan.new()
	if weapon.is_unarmed() or weapon.natural:
		return plan
	# Mains disponibles pour des armes : celles qui ne tiennent pas le
	# bouclier et n'agrippent personne.
	var capacity := actor.hand_count() - Grappling.grappled_by(state, actor).size()
	var held: Array[ItemDef] = actor.held.duplicate()
	var locked: Array[ItemDef] = []
	if busy != null and held.has(busy):
		locked.append(busy)
	var thrown := kind == Targeting.AttackKind.RANGED and weapon.has_property(WeaponDef.THROWN)
	var steps: Array[HandStep] = []
	if held.count(weapon) - locked.count(weapon) > 0:
		plan.throws_held = thrown
	else:
		# L'arme n'est pas en main : rangée, ou au sol à portée de main.
		var source: HandStep = null
		if Inventory.stowed(actor, weapon) <= 0:
			var ground_item := GroundItems.item_in_reach(state, actor, weapon.id)
			if ground_item == null:
				plan.reason = Action.NO_WEAPON
				return plan
			source = HandStep.new(HandStep.Kind.PICK_UP, weapon, ground_item.cell)
		elif not thrown:
			source = HandStep.new(HandStep.Kind.DRAW, weapon)
		# Il faut une main libre pour la prendre.
		if capacity <= 0:
			plan.reason = Action.GRAPPLING_HAND
			return plan
		if held.size() >= capacity:
			var stowed := _stow_candidate(held, locked, weapon)
			if stowed == null:
				plan.reason = Action.NO_FREE_HAND
				return plan
			steps.append(HandStep.new(HandStep.Kind.STOW, stowed))
			held.erase(stowed)
		if source != null:
			steps.append(source)
			held.append(weapon)
			plan.throws_held = thrown
	if weapon.has_property(WeaponDef.TWO_HANDED) and not thrown:
		# Le bouclier ne se range pas en combat : pas d'arme à deux mains.
		if actor.hand_count() < COUNT:
			plan.reason = Action.NO_FREE_HAND
			return plan
		# L'autre main doit être libre au moment d'attaquer.
		var others := held.duplicate()
		others.erase(weapon)
		for other: ItemDef in others:
			if locked.has(other):
				plan.reason = Action.NO_FREE_HAND
				return plan
			steps.append(HandStep.new(HandStep.Kind.STOW, other))
		if capacity < COUNT:
			plan.reason = Action.GRAPPLING_HAND
			return plan
	var during := 1 if in_attack_action else 0
	var free := 1 if state.active() == actor and not state.object_interaction_used else 0
	if steps.size() > during + free:
		plan.reason = Action.TOO_MANY_HAND_STEPS
		return plan
	plan.steps = steps
	plan.during_attack = not steps.is_empty() and during == 1
	plan.uses_interaction = steps.size() > during
	return plan


## Gestes pour avoir une main libre avant d'agripper (« if you have a hand
## free to grab it ») : ranger la dernière arme prise, pendant l'attaque
## (`in_attack_action`) ou par l'interaction gratuite de son tour. Une
## réaction n'a que l'interaction gratuite, et seulement pendant son tour.
static func for_grapple(state: CombatState, actor: Combatant, in_attack_action: bool) -> HandsPlan:
	var plan := HandsPlan.new()
	if Grappling.free_hands(state, actor) > 0:
		return plan
	if actor.held.is_empty():
		plan.reason = Action.GRAPPLING_HAND
		return plan
	var during := 1 if in_attack_action else 0
	var free := 1 if state.active() == actor and not state.object_interaction_used else 0
	if during + free < 1:
		plan.reason = Action.NO_FREE_HAND
		return plan
	plan.steps = [HandStep.new(HandStep.Kind.STOW, actor.held.back())]
	plan.during_attack = during == 1
	plan.uses_interaction = during == 0
	return plan


## Fait les gestes d'un plan possible.
static func apply(state: CombatState, actor: Combatant, plan: HandsPlan) -> Array[CombatEvent]:
	assert(plan.is_possible(), "Plan de gestes impossible : %s" % plan.reason)
	if plan.uses_interaction:
		state.object_interaction_used = true
	var events: Array[CombatEvent] = []
	for step in plan.steps:
		perform(state, actor, step)
		events.append(HandsChangedEvent.new(actor, step))
	return events


## Un geste, sans en vérifier ni en compter le coût.
static func perform(state: CombatState, actor: Combatant, step: HandStep) -> void:
	match step.kind:
		HandStep.Kind.DRAW:
			actor.held.append(step.item)
		HandStep.Kind.STOW:
			actor.held.erase(step.item)
		HandStep.Kind.PICK_UP:
			var ground_item := GroundItems.item_at(state, step.cell, step.item.id)
			assert(ground_item != null, "Rien à ramasser en %s." % step.cell)
			state.ground.erase(ground_item)
			var own := Inventory.receive(actor, ground_item.item)
			if ground_item.charges >= 0:
				actor.quantities[own.id] = ground_item.charges
			Inventory.note_picked_up(state, actor, own, ground_item.owner)
			actor.held.append(own)


## Arme lancée : elle quitte la main (ou la ceinture) et tombe sur la case
## visée. Décision de MJ : le SRD ne dit pas où ; on la pose là, touchée ou
## non.
static func throw(state: CombatState, actor: Combatant, weapon: WeaponDef, cell: Vector2i, from_hand: bool) -> void:
	if from_hand:
		actor.held.erase(weapon)
	actor.quantities[weapon.id] = actor.quantity(weapon) - 1
	state.ground.append(GroundItem.new(weapon, cell, Inventory.owner_on_release(state, actor, weapon)))


## Arme à ranger pour libérer une main : la dernière prise, sauf l'arme
## voulue et celle qui a déjà frappé. `null` s'il n'y en a pas.
static func _stow_candidate(held: Array[ItemDef], locked: Array[ItemDef], wanted: ItemDef) -> ItemDef:
	for i in range(held.size() - 1, -1, -1):
		if held[i] != wanted and not locked.has(held[i]):
			return held[i]
	for i in range(held.size() - 1, -1, -1):
		if not locked.has(held[i]):
			return held[i]
	return null
