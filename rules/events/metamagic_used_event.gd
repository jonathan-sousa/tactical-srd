## Métamagie : un Ensorceleur a changé le sort qu'il lance avec une option
## (MetamagicFeature), payée en points de sorcellerie.
class_name MetamagicUsedEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
## L'option (MetamagicFeature.CAREFUL_SPELL, QUICKENED_SPELL).
var option: StringName
var points_left: int
## Sort prudent : les créatures épargnées (vide pour une autre option).
var protected: Array[Combatant] = []


func _init(p_combatant: Combatant, p_spell: SpellDef, p_option: StringName, p_protected: Array[Combatant]) -> void:
	combatant = p_combatant
	spell = p_spell
	option = p_option
	protected = p_protected
	points_left = p_combatant.uses_left(Feature.FONT_OF_MAGIC)
