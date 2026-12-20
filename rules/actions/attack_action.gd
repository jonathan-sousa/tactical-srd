## Action Attaque : une attaque avec l'arme choisie, au corps à corps ou à
## distance selon l'arme et la distance (voir Targeting.attack_kind).
##
## On vise une case. D'habitude, c'est celle d'un ennemi qu'on voit. Contre
## un ennemi caché, on vise à l'aveugle la case où on le croit (SRD « Unseen
## Attackers and Targets ») : désavantage s'il y est, échec s'il n'y est pas.
##
## L'arme doit être en main : les gestes nécessaires (sortir, ranger,
## ramasser) se font avant l'attaque, voir Hands. Une arme lancée tombe sur
## la case visée.
##
## La frappe à mains nues (WeaponDef.unarmed_strike) s'y joue comme une
## arme : c'est son option Dégâts. Agripper et Pousser : UnarmedStrikeAction.
class_name AttackAction
extends Action

const ID := &"attack"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "attack"

## Case visée.
var cell: Vector2i
## Cible désignée (un ennemi qu'on voit), ou `null` pour une case visée à
## l'aveugle : la cible est alors celui qui s'y trouve vraiment, s'il y en a.
var target: Combatant
var weapon: WeaponDef
## Attaque de la main libre (propriété Light) : en action bonus, après
## l'action Attaque avec une autre arme Légère du même tour. Réservée aux
## personnages : un monstre suit son bloc de statistiques.
var off_hand: bool = false


## Sans arme précisée, on prend l'arme de corps à corps du combattant.
func _init(p_actor: Combatant, p_target: Combatant, p_weapon: WeaponDef = null) -> void:
	super(p_actor)
	target = p_target
	if p_target != null:
		cell = p_target.cell
	weapon = p_weapon if p_weapon != null else p_actor.melee_weapon()


## Attaque à l'aveugle d'une case, quand un ennemi est caché.
static func at_cell(p_actor: Combatant, p_cell: Vector2i, p_weapon: WeaponDef = null) -> AttackAction:
	var action := AttackAction.new(p_actor, null, p_weapon)
	action.cell = p_cell
	return action


func is_blind() -> bool:
	return target == null


func _cost(_state: CombatState) -> Cost:
	if not off_hand:
		return Cost.ACTION
	return Cost.FREE if uses_nick() else Cost.BONUS_ACTION


## Attaque de la main libre faite dans l'action Attaque, sans action bonus
## (maîtrise Nick de l'arme qui frappe, SRD « When you make the extra attack
## of the Light property, you can make it as part of the Attack action
## instead of as a Bonus Action »). Toujours, quand on le peut : c'est un
## choix sans perte, l'action bonus reste libre.
func uses_nick() -> bool:
	return off_hand and weapon != null and weapon.mastery == WeaponDef.NICK and actor.definition.masters(weapon)


func _validate(state: CombatState) -> StringName:
	if off_hand:
		var reason := _validate_off_hand(state)
		if not reason.is_empty():
			return reason
	elif _is_action_spent(state):
		return ACTION_ALREADY_USED
	if weapon == null or (not weapon.is_unarmed() and not actor.items.has(weapon)):
		return NO_WEAPON
	if weapon.has_property(WeaponDef.AMMUNITION) and actor.quantity(weapon) <= 0:
		return NO_AMMUNITION
	if is_blind():
		# Viser une case n'a de sens que si un ennemi se cache quelque part.
		if Stealth.hidden_enemies_of(state, actor).is_empty():
			return NO_TARGET
		var occupant := state.combatant_at(cell)
		if occupant != null and not Stealth.is_hidden_from(state, occupant, actor):
			return NO_TARGET
	else:
		if target.side == actor.side:
			return TARGET_NOT_ENEMY
		if target.dead:
			return TARGET_DEAD
		if Stealth.is_hidden_from(state, target, actor):
			return NO_TARGET
		if Conditions.is_charmed_by(state, actor, target):
			return CHARMED_BY_TARGET
	if Targeting.attack_kind_at(actor, cell, weapon) == Targeting.AttackKind.NONE:
		return TARGET_OUT_OF_RANGE if weapon.has_range() else TARGET_OUT_OF_REACH
	# Un obstacle entre les deux est un abri total : on ne peut pas viser.
	if not Targeting.has_line_of_sight_to(state, actor, cell):
		return TARGET_NOT_VISIBLE
	var reason := hands_plan(state).reason
	# Main libre : la même arme, sans autre exemplaire à portée de main.
	if off_hand and reason == NO_WEAPON and weapon == state.light_attack_weapon:
		return OFF_HAND_WEAPON
	return reason


## Gestes à faire pour avoir l'arme en main au moment de frapper. La main
## libre n'est pas l'action Attaque ; l'arme qui a déjà frappé (sauf si elle
## a été lancée) ne compte pas pour elle.
func hands_plan(state: CombatState) -> HandsPlan:
	var kind := Targeting.attack_kind_at(actor, cell, weapon)
	var busy: WeaponDef = null
	if off_hand and not state.light_attack_thrown:
		busy = state.light_attack_weapon
	return Hands.for_attack(state, actor, weapon, kind, not off_hand, busy)


## Main libre : action bonus libre, après une attaque avec une arme Légère,
## et avec une autre arme Légère. Deux dagues sont deux armes : il en faut
## encore une en main, autre que celle qui a frappé (sauf si elle a été
## lancée).
func _validate_off_hand(state: CombatState) -> StringName:
	if actor.definition.monster or not is_off_hand_open(state):
		return NO_OFF_HAND_ATTACK
	if state.bonus_action_used and not uses_nick():
		return BONUS_ACTION_ALREADY_USED
	if weapon == null or not weapon.has_property(WeaponDef.LIGHT):
		return OFF_HAND_WEAPON
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var plan := hands_plan(state)
	var kind := Targeting.attack_kind_at(actor, cell, weapon)
	var events := Hands.apply(state, actor, plan)
	if kind == Targeting.AttackKind.RANGED:
		if weapon.has_property(WeaponDef.THROWN):
			Hands.throw(state, actor, weapon, cell, plan.throws_held)
		elif weapon.has_property(WeaponDef.AMMUNITION) and actor.quantities.has(weapon.id):
			# Les flèches du Gobelin ne sont pas comptées (pas de nombre dans son
			# bloc de statistiques) : seules celles du Roublard s'épuisent.
			actor.quantities[weapon.id] = actor.quantity(weapon) - 1
	if off_hand:
		if not uses_nick():
			state.bonus_action_used = true
		# Une seule attaque en plus par tour, en action bonus ou par Nick.
		state.light_attack_weapon = null
		state.light_attack_thrown = false
	else:
		_spend_action(state)
		# Une attaque préparée se joue hors du tour : elle n'ouvre pas
		# l'attaque de la main libre.
		if not readied and weapon.has_property(WeaponDef.LIGHT):
			state.light_attack_weapon = weapon
			state.light_attack_thrown = (Targeting.attack_kind_at(actor, cell, weapon) == Targeting.AttackKind.RANGED)
	var actual_target := target if target != null else state.combatant_at(cell)
	if actual_target == null:
		events.append(EmptyCellAttackedEvent.new(actor, cell, weapon))
		return events
	events.append_array(AttackSequence.begin(state, actor, actual_target, weapon, dice, false, null, off_hand, readied))
	return events


func to_dict() -> Dictionary:
	return {
		"type": RECORD,
		"cell": RecordFields.cell_to_array(cell),
		"weapon": str(weapon.id),
		"blind": is_blind(),
		"off_hand": off_hand,
	}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var target_cell: Variant = RecordFields.array_to_cell(entry.get("cell"))
	var record_weapon := RecordFields.weapon(actor, entry.get("weapon"))
	# `off_hand` : absent des enregistrements d'avant le Roublard.
	var record_off_hand: Variant = entry.get("off_hand", false)
	if (
		target_cell == null
		or record_weapon == null
		or typeof(entry.get("blind")) != TYPE_BOOL
		or typeof(record_off_hand) != TYPE_BOOL
	):
		return null
	var attack: AttackAction
	if entry["blind"]:
		attack = AttackAction.at_cell(actor, target_cell, record_weapon)
	else:
		var actual_target := state.combatant_at(target_cell)
		if actual_target == null:
			return null
		attack = AttackAction.new(actor, actual_target, record_weapon)
	attack.off_hand = record_off_hand
	return attack


## L'arme peut-elle servir à attaquer maintenant ? La frappe à mains nues,
## toujours ; une arme portée ou à portée de main (ramassée pendant
## l'attaque), avec des munitions si elle en demande.
## L'attaque de la main libre est-elle ouverte ce tour ? Il faut avoir
## frappé avec une arme Légère par l'action Attaque.
static func is_off_hand_open(state: CombatState) -> bool:
	return state.light_attack_weapon != null


## A-t-il de quoi se battre à deux armes : deux armes Légères au moins (un
## personnage : les monstres n'ont pas cette règle) ?
static func has_off_hand_weapons(actor: Combatant) -> bool:
	if actor.definition.monster:
		return false
	var light := 0
	for weapon in actor.weapons():
		if weapon.has_property(WeaponDef.LIGHT):
			light += 1
	return light >= 2


static func is_weapon_available(state: CombatState, actor: Combatant, weapon: WeaponDef) -> bool:
	if weapon.is_unarmed():
		return true
	if weapon.has_property(WeaponDef.AMMUNITION) and actor.quantity(weapon) <= 0:
		return false
	return Inventory.carried(actor, weapon) > 0 or GroundItems.item_in_reach(state, actor, weapon.id) != null
