## Un sort à effet (EffectSpells : Bénédiction, Bouclier de la foi) est
## lancé : ses cibles en ont l'effet tant que dure la Concentration du
## lanceur.
class_name EffectSpellCastEvent
extends CombatEvent

var combatant: Combatant
var spell: SpellDef
var targets: Array[Combatant]
var slots_left: int
var free_cast: Feature = null


func _init(p_combatant: Combatant, p_spell: SpellDef, p_targets: Array[Combatant], p_slots_left: int) -> void:
	combatant = p_combatant
	spell = p_spell
	targets = p_targets.duplicate()
	slots_left = p_slots_left
