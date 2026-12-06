## Action Magie (SRD « Magic ») : « you cast a spell that has a casting time
## of an action or use a feature or magic item that requires a Magic
## action ». Dans le jeu, la magie vient d'un objet magique à charges
## (MagicItemDef, la Baguette de projectiles magiques), qui lance son sort
## (SpellDef, Projectile magique) :
## - « you can expend no more than 3 charges to cast Magic Missile from
##   it » : une charge, le sort à son niveau ; une charge de plus, un niveau
##   de plus (MagicItemDef.max_charges_per_use) ;
## - chaque fléchette frappe une créature que l'on voit, à portée du sort,
##   sans jet d'attaque ; elles frappent en même temps ;
## - un sort lancé depuis un objet ne demande pas de composantes (« requires
##   no components ») : il ne fait pas sortir de sa cachette ;
## - la dernière charge dépensée, on lance 1d20 : sur un 1, l'objet tombe en
##   poussière (MagicItemDef.crumbles_on_last_charge).
## Il faut tenir l'objet : le sortir prend l'interaction gratuite du tour
## (Hands), avec une main libre.
class_name MagicAction
extends Action

const ID := &"magic"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "magic"

var item: MagicItemDef
var charges: int
## Une cible par fléchette, dans l'ordre ; la même autant de fois qu'on veut.
var targets: Array[Combatant] = []


func _init(p_actor: Combatant, p_item: MagicItemDef, p_charges: int, p_targets: Array[Combatant]) -> void:
	super(p_actor)
	item = p_item
	charges = p_charges
	targets = p_targets


## Fléchettes du sort de `magic_item` pour ce nombre de charges (3, 4 ou 5
## pour la baguette).
static func darts_for(magic_item: MagicItemDef, p_charges: int) -> int:
	return magic_item.spell.darts_at(magic_item.spell.level + p_charges - 1)


## Charges que `combatant` peut dépenser d'un coup avec `magic_item` : la
## limite de l'objet, et pas plus qu'il n'en reste.
static func max_charges(combatant: Combatant, magic_item: MagicItemDef) -> int:
	return mini(magic_item.max_charges_per_use, combatant.quantity_of(magic_item.id))


## Refus pour ce nombre de charges, ou vide : de 1 à la limite de l'objet,
## et pas plus qu'il n'en reste. Vaut pour l'action Magie et pour la Magie
## préparée.
static func charges_reason_for(caster: Combatant, magic_item: MagicItemDef, p_charges: int) -> StringName:
	if p_charges < 1 or p_charges > magic_item.max_charges_per_use:
		return INVALID_CHOICE
	if caster.quantity_of(magic_item.id) < p_charges:
		return NO_USES_LEFT
	return &""


## Objet magique que `combatant` porte (la baguette), ou `null`.
static func magic_item_of(combatant: Combatant) -> MagicItemDef:
	for owned in combatant.items:
		if owned is MagicItemDef and Inventory.carried(combatant, owned) > 0:
			return owned as MagicItemDef
	return null


## Créature que l'on peut viser avec le sort de `magic_item` : vivante, vue,
## à portée.
static func validate_target(
	state: CombatState, caster: Combatant, magic_item: MagicItemDef, target: Combatant
) -> StringName:
	if target == null or target.dead:
		return NO_TARGET
	if target != caster and not Targeting.can_see(state, caster, target):
		return TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > magic_item.spell.range_feet:
		return TARGET_OUT_OF_RANGE
	return &""


## Faut-il sortir la baguette avant de lancer ? Vide si elle est en main ou
## si l'interaction gratuite de son tour peut la sortir, sinon la raison.
static func hands_reason_for(state: CombatState, caster: Combatant, wand: MagicItemDef) -> StringName:
	if caster.held.has(wand):
		return &""
	if state.active() != caster or state.object_interaction_used:
		return NOT_HELD
	if Grappling.free_hands(state, caster) <= 0:
		return NO_FREE_HAND
	return &""


## La baguette passe en main si elle n'y est pas (interaction gratuite).
static func draw_if_needed(state: CombatState, caster: Combatant, wand: MagicItemDef) -> Array[CombatEvent]:
	if caster.held.has(wand):
		return []
	state.object_interaction_used = true
	var draw := HandStep.new(HandStep.Kind.DRAW, wand)
	Hands.perform(state, caster, draw)
	return [HandsChangedEvent.new(caster, draw)]


## Dépense des charges ; la dernière dépensée, 1d20 : sur un 1, la baguette
## tombe en poussière (elle quitte les mains et l'inventaire, et celui de
## son propriétaire si le lanceur l'avait ramassée).
static func spend_charges(
	state: CombatState, caster: Combatant, wand: MagicItemDef, spent: int, dice: Dice
) -> ChargesSpentEvent:
	var left := caster.quantity_of(wand.id) - spent
	caster.quantities[wand.id] = left
	var event := ChargesSpentEvent.new(caster, wand, spent, left)
	if left == 0 and wand.crumbles_on_last_charge:
		event.last_charge_roll = dice.roll_die(20)
		if event.last_charge_roll == 1:
			event.destroyed = true
			Inventory.destroy(state, caster, wand)
	return event


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if readied:
		# Sort préparé : déjà lancé (charges dépensées), on libère son énergie.
		if charges < 1 or charges > item.max_charges_per_use or targets.size() != darts_for(item, charges):
			return INVALID_CHOICE
		for target in targets:
			var reason := validate_target(state, actor, item, target)
			if not reason.is_empty():
				return reason
		return &""
	# Un objet qu'il n'a pas n'est pas dans `items` : Inventory.carried ne le
	# saurait pas (il ne compte que ce qui manque, `lost`).
	if item == null or actor.item_by_id(item.id) == null or Inventory.carried(actor, item) <= 0:
		return NO_WEAPON
	var charges_reason := charges_reason_for(actor, item, charges)
	if not charges_reason.is_empty():
		return charges_reason
	if targets.size() != darts_for(item, charges):
		return INVALID_CHOICE
	for target in targets:
		var reason := validate_target(state, actor, item, target)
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
		spent = spend_charges(state, actor, item, charges, dice)
	var left := actor.quantity_of(item.id) if spent == null else spent.charges_left
	var damage: Array[int] = []
	var totals: Dictionary[Combatant, int] = {}
	var dart_damage := DiceExpression.parse(item.spell.dart_damage)
	for target in targets:
		var dart := dart_damage.modifier
		for i in dart_damage.count:
			dart += dice.roll_die(dart_damage.sides)
		damage.append(dart)
		totals[target] = totals.get(target, 0) + dart
	var missile := MagicMissileCastEvent.new(actor, item, charges, targets, damage, left)
	if spent != null:
		missile.last_charge_roll = spent.last_charge_roll
		missile.destroyed = spent.destroyed
	missile.readied = readied
	events.append(missile)
	# Les fléchettes frappent en même temps : chaque cible subit leur somme.
	for target: Combatant in totals:
		events.append_array(HitPoints.apply_damage(state, target, totals[target], item.spell.damage_type))
	events.append_array(state.check_end())
	return events


func to_dict() -> Dictionary:
	var cells: Array = []
	for dart_target in targets:
		cells.append(RecordFields.cell_to_array(dart_target.cell))
	return {"type": RECORD, "item": str(item.id), "charges": charges, "targets": cells}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	# Une baguette tombée en poussière en préparant le sort : on la retrouve
	# parmi les armes du jeu.
	var magic_item := RecordFields.item(actor, entry.get("item"), true) as MagicItemDef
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
