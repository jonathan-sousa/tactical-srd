## Action Magie (SRD « Magic ») : « you cast a spell that has a casting time
## of an action or use a feature or magic item that requires a Magic
## action ». Dans le jeu, la seule source de magie est la Baguette de
## projectiles magiques (SRD « Wand of Magic Missiles ») :
## - « While holding it, you can expend no more than 3 charges to cast
##   Magic Missile from it » : une charge, le sort de niveau 1 ; une charge
##   de plus, un niveau de plus ;
## - Projectile magique (« Magic Missile ») : trois fléchettes, une de plus
##   par niveau ; chacune frappe une créature que l'on voit à 120 ft, sans
##   jet d'attaque, pour 1d4 + 1 dégâts de force ; elles frappent en même
##   temps ;
## - un sort lancé depuis un objet ne demande pas de composantes (« requires
##   no components ») : il ne fait pas sortir de sa cachette ;
## - la dernière charge dépensée, on lance 1d20 : sur un 1, la baguette
##   tombe en poussière.
## Il faut tenir la baguette : la sortir prend l'interaction gratuite du tour
## (Hands), avec une main libre.
class_name MagicAction
extends Action

const ID := &"magic"
const MAX_CHARGES := 3
## Fléchettes du sort de niveau 1.
const BASE_DARTS := 3
const RANGE_FEET := 120
## Dégâts d'une fléchette : 1d4 + 1.
const DART_DIE := 4
const DART_BONUS := 1

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "magic"

var item: WeaponDef
var charges: int
## Une cible par fléchette, dans l'ordre ; la même autant de fois qu'on veut.
var targets: Array[Combatant] = []


func _init(p_actor: Combatant, p_item: WeaponDef, p_charges: int, p_targets: Array[Combatant]) -> void:
	super(p_actor)
	item = p_item
	charges = p_charges
	targets = p_targets


## Fléchettes pour ce nombre de charges : 3, 4 ou 5.
static func darts_for(p_charges: int) -> int:
	return BASE_DARTS + p_charges - 1


## Objet magique que `combatant` porte (la baguette), ou `null`.
static func magic_item_of(combatant: Combatant) -> WeaponDef:
	for weapon in combatant.weapons:
		if weapon.kind == WeaponDef.Kind.ITEM and weapon.charges > 0 and Inventory.carried(combatant, weapon) > 0:
			return weapon
	return null


## Créature que l'on peut viser : vivante, vue, à 120 ft.
static func can_target(state: CombatState, caster: Combatant, target: Combatant) -> StringName:
	if target == null or target.is_dead:
		return NO_TARGET
	if target != caster and not Targeting.can_see(state, caster, target):
		return TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > RANGE_FEET:
		return TARGET_OUT_OF_RANGE
	return &""


## Faut-il sortir la baguette avant de lancer ? Vide si elle est en main ou
## si l'interaction gratuite de son tour peut la sortir, sinon la raison.
static func hands_reason_for(state: CombatState, caster: Combatant, wand: WeaponDef) -> StringName:
	if caster.held.has(wand):
		return &""
	if state.active() != caster or state.object_interaction_used:
		return NOT_HELD
	if Grappling.free_hands(state, caster) <= 0:
		return NO_FREE_HAND
	return &""


## La baguette passe en main si elle n'y est pas (interaction gratuite).
static func draw_if_needed(state: CombatState, caster: Combatant, wand: WeaponDef) -> Array[CombatEvent]:
	if caster.held.has(wand):
		return []
	state.object_interaction_used = true
	var draw := HandStep.new(HandStep.Kind.DRAW, wand)
	Hands.perform(state, caster, draw)
	return [HandsChangedEvent.new(caster, draw)]


## Dépense des charges ; la dernière dépensée, 1d20 : sur un 1, la baguette
## tombe en poussière (elle quitte les mains et l'inventaire).
static func spend_charges(caster: Combatant, wand: WeaponDef, spent: int, dice: Dice) -> ChargesSpentEvent:
	var left := caster.quantity_of(wand.id) - spent
	caster.quantities[wand.id] = left
	var event := ChargesSpentEvent.new(caster, wand, spent, left)
	if left == 0:
		event.last_charge_roll = dice.roll_die(20)
		if event.last_charge_roll == 1:
			event.destroyed = true
			caster.held.erase(wand)
			caster.weapons.erase(wand)
			caster.found.erase(wand.id)
			caster.quantities.erase(wand.id)
	return event


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _action_spent(state):
		return ACTION_ALREADY_USED
	if readied:
		# Sort préparé : déjà lancé (charges dépensées), on libère son énergie.
		if charges < 1 or charges > MAX_CHARGES or targets.size() != darts_for(charges):
			return INVALID_CHOICE
		for target in targets:
			var reason := can_target(state, actor, target)
			if not reason.is_empty():
				return reason
		return &""
	if item == null or item.kind != WeaponDef.Kind.ITEM or Inventory.carried(actor, item) <= 0:
		return NO_WEAPON
	if charges < 1 or charges > MAX_CHARGES:
		return INVALID_CHOICE
	if actor.quantity_of(item.id) < charges:
		return NO_USES_LEFT
	if targets.size() != darts_for(charges):
		return INVALID_CHOICE
	for target in targets:
		var reason := can_target(state, actor, target)
		if not reason.is_empty():
			return reason
	return hands_reason_for(state, actor, item)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var events: Array[CombatEvent] = []
	var spent: ChargesSpentEvent = null
	if readied:
		# L'énergie gardée part : la Concentration n'a plus d'objet.
		Effects.remove_effect(state, actor, Effect.CONCENTRATING)
	else:
		events.append_array(draw_if_needed(state, actor, item))
		spent = spend_charges(actor, item, charges, dice)
	var left := actor.quantity_of(item.id) if spent == null else spent.charges_left
	var damage: Array[int] = []
	var totals: Dictionary[Combatant, int] = {}
	for target in targets:
		var dart := dice.roll_die(DART_DIE) + DART_BONUS
		damage.append(dart)
		totals[target] = totals.get(target, 0) + dart
	var missile := MagicMissileEvent.new(actor, item, charges, targets, damage, left)
	if spent != null:
		missile.last_charge_roll = spent.last_charge_roll
		missile.destroyed = spent.destroyed
	missile.readied = readied
	events.append(missile)
	# Les fléchettes frappent en même temps : chaque cible subit leur somme.
	for target: Combatant in totals:
		events.append_array(HitPoints.apply_damage(state, target, totals[target], DamageType.Type.FORCE))
	events.append_array(state.check_end())
	return events


func to_record() -> Dictionary:
	var cells: Array = []
	for dart_target in targets:
		cells.append(RecordFields.cell_to_array(dart_target.position))
	return {"type": RECORD, "item": str(item.id), "charges": charges, "targets": cells}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(entry: Dictionary, actor: Combatant, state: CombatState) -> Action:
	# Une baguette tombée en poussière en préparant le sort : on la retrouve
	# parmi les armes du jeu.
	var magic_item := RecordFields.weapon(actor, entry.get("item"), true)
	var magic_charges: Variant = entry.get("charges")
	var magic_cells: Variant = entry.get("targets")
	if magic_item == null or not RecordFields.is_whole_number(magic_charges) or typeof(magic_cells) != TYPE_ARRAY:
		return null
	var magic_targets: Array[Combatant] = []
	for raw_cell: Variant in magic_cells:
		var magic_target := RecordFields.combatant_at(state, raw_cell)
		if magic_target == null:
			return null
		magic_targets.append(magic_target)
	return MagicAction.new(actor, magic_item, int(magic_charges), magic_targets)
