## Renvoi des morts-vivants (Conduit divin du Clerc niveau 2, SRD « Turn
## Undead ») : par l'action Magie, chaque mort-vivant choisi à 30 pieds ou
## moins fait un jet de sauvegarde de Sagesse contre le DD des sorts du
## Clerc. Raté, il est effrayé et neutralisé (Frightened, Incapacitated)
## pendant une minute, et s'éloigne du Clerc autant qu'il peut à ses tours.
## L'effet prend fin sur lui s'il subit des dégâts, et sur tous si le Clerc
## est neutralisé ou meurt. Une utilisation de Conduit divin.
##
## Décisions de MJ (docs/rules-deviations.md) : les morts-vivants choisis
## sont tous les ennemis morts-vivants à portée, pas déjà renvoyés ; la fuite
## est menée par l'IA (EnemyAI).
class_name TurnUndeadAction
extends Action

const ID := &"turn_undead"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "turn_undead"

const RANGE_FEET := 30
## « for 1 minute » : 10 rounds.
const ROUNDS := 10
## Raison des sauvegardes (SavingThrowRolledEvent.reason).
const REASON := &"turn_undead"


func _init(p_actor: Combatant) -> void:
	super(p_actor)


## Morts-vivants ennemis de `cleric` à 30 pieds ou moins, vivants et pas
## déjà renvoyés, dans l'ordre d'initiative : l'ordre de leurs sauvegardes.
static func targets(state: CombatState, cleric: Combatant) -> Array[Combatant]:
	var found: Array[Combatant] = []
	for entry in state.initiative:
		var target := entry.combatant
		if (
			not target.dead
			and target.side != cleric.side
			and target.definition.creature_type == CharacterDef.UNDEAD
			and Targeting.distance_feet(cleric, target) <= RANGE_FEET
			and not Effects.has_effect(state, target, Effect.TURNED)
		):
			found.append(target)
	return found


## Des dégâts : le renvoi de `target` prend fin (HitPoints).
static func end_on_damage(state: CombatState, target: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var turned := Effects.effect_on(state, target, Effect.TURNED)
	if turned != null:
		events.append_array(_end(state, target, turned.source))
	return events


## `cleric` est neutralisé ou meurt : ceux qu'il a renvoyés ne le sont plus.
static func end_from(state: CombatState, cleric: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	for effect: Effect in state.effects.duplicate():
		if effect.id == Effect.TURNED and effect.source == cleric:
			events.append_array(_end(state, effect.target, cleric))
	return events


static func _end(state: CombatState, target: Combatant, cleric: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	# Comme au début, une seule annonce : « n'est plus renvoyé ».
	Effects.remove_effect_from(state, target, Effect.FRIGHTENED, cleric)
	if Effects.remove_effect_from(state, target, Effect.TURNED, cleric):
		events.append(EffectEndedEvent.new(target, Effect.TURNED))
	return events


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
	if targets(state, actor).is_empty():
		return NO_TARGET
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	actor.spend_use(Feature.CHANNEL_DIVINITY)
	var turned := targets(state, actor)
	var dc := AreaSpells.save_dc(state, actor)
	var events: Array[CombatEvent] = [TurnUndeadUsedEvent.new(actor, turned, dc)]
	events.append_array(_save_from(state, turned, 0, dc, dice))
	return events


## Sauvegarde du mort-vivant `index`, puis la suite.
func _save_from(state: CombatState, turned: Array[Combatant], index: int, dc: int, dice: Dice) -> Array[CombatEvent]:
	if index == turned.size():
		return state.check_end()
	var target := turned[index]
	var then := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		if not success:
			events.append_array(_turn(state, target))
		events.append_array(_save_from(state, turned, index + 1, dc, next_dice))
		return events
	return SavingThrows.roll(state, target, Abilities.Ability.WISDOM, dc, REASON, actor, then, dice)


## Sauvegarde ratée : effrayé et neutralisé par le Clerc pendant une minute.
## Neutralisé, il perd sa Concentration.
func _turn(state: CombatState, target: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var end := state.round + ROUNDS
	# Une seule annonce, « renvoyé » : elle dit déjà « effrayé ».
	Effects.add_effect(state, Effect.new(Effect.FRIGHTENED, target, actor, Effect.Expiry.ROUND_REACHED, end))
	events.append_array(
		Effects.apply_effect(state, Effect.new(Effect.TURNED, target, actor, Effect.Expiry.ROUND_REACHED, end))
	)
	events.append_array(Concentration.lose(state, target, ConcentrationLostEvent.DOWN))
	return events


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict`.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return TurnUndeadAction.new(actor)
