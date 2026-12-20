## Sorcellerie innée (Ensorceleur niveau 1, SRD 5.2.1 « Innate Sorcery ») :
## « As a Bonus Action, you can unleash that magic for 1 minute » : le DD
## des sorts d'Ensorceleur augmente de 1, et leurs jets d'attaque ont
## l'avantage. Deux utilisations, rendues par le repos long.
##
## Une minute, ce sont 10 rounds : l'effet prend fin au début du tour du
## lanceur, 10 rounds plus tard (Effect.Expiry.ROUND_REACHED). Malevir n'a
## que des sorts d'Ensorceleur à jet d'attaque ou à sauvegarde (Bouclier,
## de Magic Initiate, n'a ni l'un ni l'autre) : l'effet vaut pour tous ses
## sorts.
class_name InnateSorceryAction
extends Action

const ID := &"innate_sorcery"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "innate_sorcery"

## Une minute, en rounds de 6 secondes.
const ROUNDS := 10


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION


func _validate(state: CombatState) -> StringName:
	if not actor.definition.has_feature(Feature.INNATE_SORCERY):
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.INNATE_SORCERY) <= 0:
		return NO_USES_LEFT
	if state.bonus_action_used:
		return BONUS_ACTION_ALREADY_USED
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	state.bonus_action_used = true
	actor.spend_use(Feature.INNATE_SORCERY)
	# Relancée avant la fin, la minute repart : un seul effet.
	Effects.remove_effect(state, actor, Effect.INNATE_SORCERY)
	var effect := Effect.new(Effect.INNATE_SORCERY, actor, actor, Effect.Expiry.ROUND_REACHED)
	effect.value = state.round + ROUNDS
	return Effects.apply_effect(state, effect)


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return InnateSorceryAction.new(actor)
