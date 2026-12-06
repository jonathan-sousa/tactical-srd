## Actions sans jet de dés du SRD 5.2.1 (« Actions ») : Foncer, Se
## désengager, Esquiver. Chacune coûte l'action du tour, sauf si une
## capacité permet de la prendre par l'action bonus (Nimble Escape du
## Gobelin : Se désengager).
##
## Une seule classe pour les trois : elles ne diffèrent que par leur effet,
## appliqué dans `_execute`.
class_name StandardAction
extends Action

## Dash : déplacement supplémentaire égal à la vitesse.
const DASH := &"dash"
## Disengage : pas d'attaque d'opportunité pour le reste du tour.
const DISENGAGE := &"disengage"
## Dodge : attaques contre soi au désavantage jusqu'à son prochain tour.
const DODGE := &"dodge"

const ALL: Array[StringName] = [DASH, DISENGAGE, DODGE]

const ID := &"standard"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "standard"

var kind: StringName
## Par une action bonus (Features.allows_bonus_action) plutôt que par
## l'action du tour.
var bonus_action: bool


func _init(p_actor: Combatant, p_kind: StringName, p_bonus_action: bool = false) -> void:
	super(p_actor)
	assert(ALL.has(p_kind), "Action inconnue : %s" % p_kind)
	kind = p_kind
	bonus_action = p_bonus_action


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION if bonus_action else Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if bonus_action:
		if not Features.allows_bonus_action(actor, kind):
			return FEATURE_UNAVAILABLE
		if state.bonus_action_used:
			return BONUS_ACTION_ALREADY_USED
		return &""
	# Préparés, Foncer et Se désengager sont des déplacements (MoveAction) ;
	# seul Esquiver se joue tel quel.
	if readied and kind != DODGE:
		return INVALID_CHOICE
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	if bonus_action:
		state.bonus_action_used = true
	else:
		_spend_action(state)
	match kind:
		DASH:
			Movement.add_dash(state, actor)
		DISENGAGE:
			Effects.add_effect(state, Effect.new(Effect.DISENGAGED, actor, actor, Effect.Expiry.END_OF_SOURCE_TURN))
		DODGE:
			Effects.add_effect(state, Effect.new(Effect.DODGING, actor, actor, Effect.Expiry.START_OF_SOURCE_TURN))
	var feature := Features.bonus_action_feature(actor, kind) if bonus_action else null
	return [ActionTakenEvent.new(actor, kind, feature)]


func to_dict() -> Dictionary:
	return {"type": RECORD, "kind": str(kind), "bonus": bonus_action}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var record_kind: Variant = entry.get("kind")
	if (
		typeof(record_kind) != TYPE_STRING
		or not ALL.has(StringName(record_kind))
		or typeof(entry.get("bonus")) != TYPE_BOOL
	):
		return null
	return StandardAction.new(actor, StringName(record_kind), entry["bonus"])
