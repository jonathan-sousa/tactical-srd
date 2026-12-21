## Boire une potion de soins, ou la faire boire (SRD « Potion of Healing ») :
## « As a Bonus Action, you can drink it or administer it to another
## creature within 5 feet of yourself. » La créature regagne 2d4 + 2 PV
## (PotionDef.healing_dice) ; à 0 PV, elle reprend connaissance
## (Combatant.heal). La potion bue ne revient pas (Inventory.consume).
## Sortir la fiole fait partie de l'action bonus : elle ne demande ni main
## libre ni interaction (décision de MJ, voir docs/rules-deviations.md).
class_name PotionAction
extends Action

const ID := &"potion"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "potion"

var potion: PotionDef
var target: Combatant


func _init(p_actor: Combatant, p_potion: PotionDef, p_target: Combatant) -> void:
	super(p_actor)
	potion = p_potion
	target = p_target


## Potion que `combatant` porte encore, ou `null`.
static func potion_of(combatant: Combatant) -> PotionDef:
	for owned in combatant.items:
		if owned is PotionDef and combatant.quantity_of(owned.id) > 0:
			return owned as PotionDef
	return null


## Créature à qui `actor` peut faire boire une potion : lui-même, ou une
## créature vivante à 5 ft ; mourante, elle boit aussi.
static func validate_target(actor: Combatant, p_target: Combatant) -> StringName:
	if p_target == null:
		return NO_TARGET
	if p_target.dead:
		return TARGET_DEAD
	if Targeting.distance_feet(actor, p_target) > Movement.FEET_PER_SQUARE:
		return TARGET_OUT_OF_REACH
	return &""


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION


func _validate(state: CombatState) -> StringName:
	if potion == null or actor.item_by_id(potion.id) == null or actor.quantity_of(potion.id) <= 0:
		return NO_USES_LEFT
	if state.bonus_action_used:
		return BONUS_ACTION_ALREADY_USED
	return validate_target(actor, target)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	state.bonus_action_used = true
	Inventory.consume(actor, potion)
	var roll := dice.roll(DiceExpression.parse(potion.healing_dice))
	var healed := target.heal(roll.total)
	var events: Array[CombatEvent] = [
		PotionDrunkEvent.new(actor, target, potion, roll, healed, actor.quantity_of(potion.id))
	]
	# Après le combat, le dernier mourant relevé : c'est fini.
	events.append_array(state.check_end())
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD, "item": str(potion.id), "target": RecordFields.cell_to_array(target.cell)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var item := RecordFields.item(actor, entry.get("item")) as PotionDef
	var drinker := RecordFields.combatant_at(state, entry.get("target"))
	if item == null or drinker == null:
		return null
	return PotionAction.new(actor, item, drinker)
