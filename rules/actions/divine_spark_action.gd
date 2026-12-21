## Étincelle divine (Conduit divin du Clerc niveau 2, SRD « Divine Spark ») :
## par l'action Magie, une autre créature que le lanceur voit à 30 pieds ou
## moins ; 1d8 + son modificateur de Sagesse. Un allié regagne autant de PV ;
## un ennemi fait un jet de sauvegarde de Constitution contre le DD des sorts
## du lanceur : raté, il subit ces dégâts, réussi, la moitié (arrondie en
## dessous). Une utilisation de Conduit divin.
##
## Décisions de MJ (docs/rules-deviations.md) : le choix entre soigner et
## blesser suit le camp de la cible (on ne soigne pas un ennemi, on ne
## blesse pas un allié) ; le type des dégâts, radiant ou nécrotique, est
## celui qui fait le plus de mal à la cible, radiant à égalité.
class_name DivineSparkAction
extends Action

const ID := &"divine_spark"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "divine_spark"

const RANGE_FEET := 30
const DICE := "1d8"
## Raison de la sauvegarde (SavingThrowRolledEvent.reason) : celle d'une
## sauvegarde contre un sort, que le journal et la carte de jet savent dire.
const REASON := AreaSpells.REASON

var target: Combatant


func _init(p_actor: Combatant, p_target: Combatant) -> void:
	super(p_actor)
	target = p_target


## Soigne-t-il `p_target` (un allié) plutôt que de le blesser ?
static func heals(caster: Combatant, p_target: Combatant) -> bool:
	return p_target.side == caster.side


## Dés de l'Étincelle de `caster` : 1d8 + son modificateur de Sagesse.
static func expression(caster: Combatant) -> DiceExpression:
	var modifier := Abilities.modifier(caster.definition.ability_score(Abilities.Ability.WISDOM))
	return DiceExpression.parse(DICE).with_modifier(modifier)


## Radiant ou nécrotique : celui qui fait le plus de mal à `p_target`,
## radiant à égalité.
static func damage_type(p_target: Combatant, amount: int) -> DamageType.Type:
	var radiant := DamageDefenses.adjust(p_target, amount, DamageType.Type.RADIANT)
	var necrotic := DamageDefenses.adjust(p_target, amount, DamageType.Type.NECROTIC)
	return DamageType.Type.NECROTIC if necrotic > radiant else DamageType.Type.RADIANT


## Créature que l'on peut viser : une autre que le lanceur, vivante, vue, à
## 30 pieds ou moins.
static func validate_target(state: CombatState, caster: Combatant, p_target: Combatant) -> StringName:
	if p_target == null or p_target == caster:
		return NO_TARGET
	if p_target.dead:
		return TARGET_DEAD
	if not Targeting.can_see(state, caster, p_target):
		return TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, p_target) > RANGE_FEET:
		return TARGET_OUT_OF_RANGE
	if not heals(caster, p_target) and Conditions.is_charmed_by(state, caster, p_target):
		return CHARMED_BY_TARGET
	return &""


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if not actor.definition.has_feature(Feature.CHANNEL_DIVINITY):
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.CHANNEL_DIVINITY) <= 0:
		return NO_USES_LEFT
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if state.surged:
		return SURGED_ACTION_NOT_MAGIC
	return validate_target(state, actor, target)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	actor.spend_use(Feature.CHANNEL_DIVINITY)
	var roll := dice.roll(expression(actor))
	var total := maxi(0, roll.total)
	var used := DivineSparkUsedEvent.new(actor, target, roll)
	if heals(actor, target):
		used.healing = true
		used.amount = target.heal(total)
		used.hp_after = target.hp
		# Après le combat, le dernier mourant relevé : c'est fini.
		var healed: Array[CombatEvent] = [used]
		healed.append_array(state.check_end())
		return healed
	used.damage_type = damage_type(target, total)
	used.dc = AreaSpells.save_dc(state, actor)
	var events: Array[CombatEvent] = [used]
	var then := func(success: bool, _next_dice: Dice) -> Array[CombatEvent]:
		var amount := AreaSpells.half(total) if success else total
		var finish := func(_after: Dice) -> Array[CombatEvent]: return state.check_end()
		return HitPoints.apply_damage_then(state, target, amount, used.damage_type, finish)
	events.append_array(
		SavingThrows.roll(state, target, Abilities.Ability.CONSTITUTION, used.dc, REASON, actor, then, dice)
	)
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD, "cell": RecordFields.cell_to_array(target.cell)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var aimed := RecordFields.combatant_at(state, entry.get("cell"))
	return DivineSparkAction.new(actor, aimed) if aimed != null else null
