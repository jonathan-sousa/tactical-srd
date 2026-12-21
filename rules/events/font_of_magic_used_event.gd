## Source de magie : un Ensorceleur a créé un emplacement de sort avec ses
## points de sorcellerie, ou changé un emplacement en point.
class_name FontOfMagicUsedEvent
extends CombatEvent

var combatant: Combatant
## Un emplacement créé (CreateSpellSlotAction) plutôt que converti
## (ConvertSpellSlotAction).
var created: bool
var points_left: int
var slots_left: int


func _init(p_combatant: Combatant, p_created: bool) -> void:
	combatant = p_combatant
	created = p_created
	points_left = p_combatant.uses_left(Feature.FONT_OF_MAGIC)
	slots_left = p_combatant.uses_left(Feature.SPELLCASTING)
