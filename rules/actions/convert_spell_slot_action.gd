## Source de magie (Ensorceleur niveau 2, SRD « Converting Spell Slots to
## Sorcery Points ») : sans action, un emplacement de sort de niveau 1
## devient 1 point de sorcellerie, jamais au-delà du maximum de la table.
class_name ConvertSpellSlotAction
extends Action

const ID := &"convert_spell_slot"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "convert_spell_slot"


func _cost(_state: CombatState) -> Cost:
	return Cost.FREE


func _validate(_state: CombatState) -> StringName:
	var font := actor.definition.feature(Feature.FONT_OF_MAGIC)
	if font == null:
		return FEATURE_UNAVAILABLE
	if actor.uses_left(Feature.FONT_OF_MAGIC) >= font.uses_at(actor.definition.level):
		return SORCERY_POINTS_FULL
	if actor.uses_left(Feature.SPELLCASTING) <= 0:
		return NO_USES_LEFT
	return &""


func _execute(_state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	actor.spend_use(Feature.SPELLCASTING)
	actor.resources[Feature.FONT_OF_MAGIC] = actor.uses_left(Feature.FONT_OF_MAGIC) + 1
	return [FontOfMagicUsedEvent.new(actor, false)]


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return ConvertSpellSlotAction.new(actor)
