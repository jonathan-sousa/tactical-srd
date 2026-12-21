## Source de magie (Ensorceleur niveau 2, SRD « Creating Spell Slots ») :
## par l'action bonus, 2 points de sorcellerie deviennent un emplacement de
## sort de niveau 1.
##
## Décision de MJ (docs/rules-deviations.md) : pas plus d'emplacements que
## la table de l'Ensorceleur n'en donne ; il faut en avoir dépensé un.
class_name CreateSpellSlotAction
extends Action

const ID := &"create_spell_slot"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "create_spell_slot"

## « Creating Spell Slots » : un emplacement de niveau 1 coûte 2 points.
const COST := 2


## Emplacements de sort que la table donne à `combatant` à son niveau.
static func max_slots(combatant: Combatant) -> int:
	var spellcasting := combatant.definition.feature(Feature.SPELLCASTING)
	return spellcasting.uses_at(combatant.definition.level) if spellcasting != null else 0


func _cost(_state: CombatState) -> Cost:
	return Cost.BONUS_ACTION


func _validate(state: CombatState) -> StringName:
	if not actor.definition.has_feature(Feature.FONT_OF_MAGIC):
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.FONT_OF_MAGIC) < COST:
		return NO_USES_LEFT
	if actor.uses_left(Feature.SPELLCASTING) >= max_slots(actor):
		return SPELL_SLOTS_FULL
	if state.bonus_action_used:
		return BONUS_ACTION_ALREADY_USED
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	state.bonus_action_used = true
	actor.resources[Feature.FONT_OF_MAGIC] -= COST
	actor.resources[Feature.SPELLCASTING] = actor.uses_left(Feature.SPELLCASTING) + 1
	return [FontOfMagicUsedEvent.new(actor, true)]


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return CreateSpellSlotAction.new(actor)
