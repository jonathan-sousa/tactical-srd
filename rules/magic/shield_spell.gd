## Bouclier (SRD « Shield ») : « Reaction, which you take when you are hit
## by an attack roll or targeted by the Magic Missile spell. […] Until the
## start of your next turn, you have a +5 bonus to AC, including against
## the triggering attack, and you take no damage from Magic Missile. »
##
## Le seul sort de réaction : celui dont le temps d'incantation est une
## réaction (SpellDef.CastingTime.REACTION). Touchée par un jet d'attaque, la
## créature qui le connaît se voit proposer de le lancer (ShieldWindow) ; un
## 20 naturel touche quand même. Il dépense la réaction, un emplacement (un
## seul par tour, celui de l'attaquant compris) et demande une main libre.
class_name ShieldSpell
extends RefCounted

const ARMOR_CLASS_BONUS := 5


## Le sort de réaction de `caster`, ou `null`.
static func spell_of(caster: Combatant) -> SpellDef:
	for spell in CastSpellAction.spells_of(caster):
		if spell.casting_time == SpellDef.CastingTime.REACTION:
			return spell
	return null


## Bouclier est-il possible pour `target`, que l'on vient de toucher ? Il
## faut le sort, sa réaction, pouvoir agir (pas neutralisé), un emplacement (le premier du
## tour) et une main libre ; pas deux fois de suite.
static func is_offered(state: CombatState, target: Combatant) -> bool:
	var spell := spell_of(target)
	if spell == null or not target.reaction_available or Conditions.is_incapacitated(state, target):
		return false
	if Effects.has_effect(state, target, Effect.SHIELDED):
		return false
	return CastSpellAction.cast_reason(state, target, spell).is_empty()


## La touche deviendrait-elle un échec avec Bouclier ? Pas sur un 20 naturel.
static func turns_into_miss(result: AttackResult) -> bool:
	return not AttackResolver.with_armor_bonus(result, ARMOR_CLASS_BONUS).hit


## `caster` lance Bouclier : réaction et emplacement dépensés, +5 à la CA
## jusqu'au début de son prochain tour.
static func cast(state: CombatState, caster: Combatant) -> Array[CombatEvent]:
	var spell := spell_of(caster)
	caster.reaction_available = false
	var free_cast := CastSpellAction.free_cast_of(caster, spell)
	var events := CastSpellAction.begin_casting(state, caster, spell)
	Effects.add_effect(state, Effect.new(Effect.SHIELDED, caster, caster, Effect.Expiry.START_OF_SOURCE_TURN))
	var cast_event := ShieldCastEvent.new(
		caster, spell, ArmorClass.of(state, caster), caster.uses_left(Feature.SPELLCASTING)
	)
	cast_event.free_cast = free_cast
	events.append(cast_event)
	return events
