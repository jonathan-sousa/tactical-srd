## Sorts qui posent un effet sur leurs cibles tant que dure la Concentration
## du lanceur (SpellDef.target_effect, SpellDef.concentration_rounds) :
## - Bénédiction (SRD « Bless ») : jusqu'à trois créatures, +1d4 à leurs
##   jets d'attaque et de sauvegarde (BlessSpell), une minute ;
## - Bouclier de la foi (SRD « Shield of Faith ») : « A shimmering field
##   surrounds a creature of your choice within range, granting it a +2
##   bonus to Armor Class for the duration » (ArmorClass), dix minutes.
class_name EffectSpells
extends RefCounted


## Créature que le sort peut viser : vivante, en vue (soi compris), à
## portée.
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target.dead:
		return Action.TARGET_DEAD
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return Action.TARGET_OUT_OF_RANGE
	if target != caster and not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	return &""


## Lance `spell` sur `targets` : la Concentration du lanceur commence (une
## autre cesse), et chaque cible reçoit l'effet du sort jusqu'à sa fin.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, targets: Array[Combatant], free_cast: Feature
) -> Array[CombatEvent]:
	var events := Concentration.begin(state, caster, spell, spell.concentration_rounds)
	var end := Concentration.end_round(state, spell.concentration_rounds)
	for target in targets:
		Effects.add_effect(state, Effect.new(spell.target_effect, target, caster, Effect.Expiry.ROUND_REACHED, end))
	var cast_event := EffectSpellCastEvent.new(caster, spell, targets, caster.uses_left(Feature.SPELLCASTING))
	cast_event.free_cast = free_cast
	events.append(cast_event)
	return events
