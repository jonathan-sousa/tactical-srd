## Action Se cacher (SRD « Hide ») : jet de Dextérité (Discrétion) contre
## DD 15, hors de la ligne de vue de tout ennemi. Réussite : le combattant
## est caché, avec la condition Invisible, jusqu'à ce qu'il attaque ou qu'un
## ennemi le trouve : action Chercher, ou règles de MJ de `CombatState`
## (vue en fin de tour ou de déplacement, Perception passive, heurt ; voir
## docs/rules-deviations.md).
##
## Le Gobelin peut la prendre par une action bonus (Nimble Escape).
class_name HideAction
extends Action

const ID := &"hide"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "hide"

## Par une action bonus (Nimble Escape) plutôt que par l'action du tour.
var bonus_action: bool


func _init(p_actor: Combatant, p_bonus_action: bool = false) -> void:
	super(p_actor)
	bonus_action = p_bonus_action


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION if bonus_action else Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if bonus_action:
		if not Features.allows_bonus_action(actor, ID):
			return FEATURE_UNAVAILABLE
		if state.bonus_action_used:
			return BONUS_ACTION_ALREADY_USED
	elif _is_action_spent(state):
		return ACTION_ALREADY_USED
	if Stealth.is_hidden(state, actor):
		return ALREADY_HIDDEN
	if not Stealth.can_hide(state, actor):
		return SEEN_BY_ENEMY
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	if bonus_action:
		state.bonus_action_used = true
	else:
		_spend_action(state)
	var feature := Features.bonus_action_feature(actor, ID) if bonus_action else null
	return Stealth.roll_hide(state, actor, dice, feature)


func to_dict() -> Dictionary:
	return {"type": RECORD, "bonus": bonus_action}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	return HideAction.new(actor, entry["bonus"]) if typeof(entry.get("bonus")) == TYPE_BOOL else null
