## Sorts où une créature visée fait un jet de sauvegarde (SRD 5.2.1 « Saving
## Throws ») :
## - Flamme sacrée (« The target must succeed on a Dexterity saving throw
##   or take 1d8 Radiant damage. The target gains no benefit from Half
##   Cover or Three-Quarters Cover for this save ») ;
## - Immobilisation de personne (SRD « Hold Person ») : « Choose a Humanoid
##   that you can see within range. The target must succeed on a Wisdom
##   saving throw or have the Paralyzed condition for the duration. At the
##   end of each of its turns, the target repeats the save, ending the
##   spell on itself on a success. » Concentration, une minute ;
## - Injonction (SRD « Command ») : « The target must succeed on a Wisdom
##   saving throw or follow the command on its next turn. » Seul l'ordre
##   « Grovel » est joué : « The target has the Prone condition and then
##   ends its turn. »
##
## La cible est une créature que le lanceur voit, à portée (et du type que
## le sort demande). Elle fait sa sauvegarde contre le DD des sorts du
## lanceur, sans abri ; ratée, elle subit les dégâts ou l'effet du sort
## (SpellDef.save_effect), réussie, rien (pas de moitié, contrairement à un
## sort de zone).
class_name SaveSpells
extends RefCounted

## Raison de la sauvegarde (SavingThrowRolledEvent.reason) : la même que
## contre un sort de zone, une sauvegarde contre un sort.
const REASON := AreaSpells.REASON


## Créature que l'on peut viser avec `spell` : une autre que le lanceur,
## vivante, vue, à portée.
static func validate_target(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> StringName:
	if target == null or target == caster:
		return Action.NO_TARGET
	if target.dead:
		return Action.TARGET_DEAD
	if not spell.target_creature_type.is_empty() and target.definition.creature_type != spell.target_creature_type:
		return Action.TARGET_WRONG_TYPE
	if not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return Action.TARGET_OUT_OF_RANGE
	return &""


## Chance que `target` rate sa sauvegarde, de 0.0 à 1.0.
static func fail_chance(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> float:
	return 1.0 - SavingThrows.success_chance(state, target, spell.save_ability, AreaSpells.save_dc(state, caster))


## Le sort part : la Concentration commence s'il en demande une (une autre
## cesse), la sauvegarde, puis les dégâts ou l'effet si elle est ratée, et
## la fin du combat s'il est fini.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant, dice: Dice
) -> Array[CombatEvent]:
	var dc := AreaSpells.save_dc(state, caster)
	var events: Array[CombatEvent] = []
	if spell.concentration_rounds > 0:
		events.append_array(Concentration.begin(state, caster, spell, spell.concentration_rounds))
	events.append(SaveSpellCastEvent.new(caster, spell, target, dc))
	var then := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		if success:
			var none: Array[CombatEvent] = []
			return none
		if not spell.save_effect.is_empty():
			return _affect(state, caster, spell, target)
		return _strike(state, caster, spell, target, next_dice)
	events.append_array(SavingThrows.roll(state, target, spell.save_ability, dc, REASON, caster, then, dice))
	return events


static func _strike(
	state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant, dice: Dice
) -> Array[CombatEvent]:
	var expression := DiceExpression.parse(spell.damage_dice)
	var rolls: Array[int] = []
	var total := expression.modifier
	for die in expression.count:
		rolls.append(dice.roll_die(expression.sides))
		total += rolls.back()
	var events: Array[CombatEvent] = [SpellDamageRolledEvent.new(caster, spell, rolls, total)]
	var then := func(_next_dice: Dice) -> Array[CombatEvent]: return state.check_end()
	events.append_array(HitPoints.apply_damage_then(state, target, total, spell.damage_type, then))
	return events


## Sauvegarde ratée contre un sort qui pose un effet : il dure tant que dure
## la Concentration du lanceur, ou, sans Concentration (Injonction),
## jusqu'à ce que la cible obéisse. Paralysé, la cible est neutralisée :
## elle perd sa réaction, sa Concentration, et ceux qu'elle a renvoyés ne
## le sont plus.
static func _affect(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> Array[CombatEvent]:
	var effect := Effect.new(spell.save_effect, target, caster, Effect.Expiry.UNTIL_REMOVED)
	if spell.concentration_rounds > 0:
		effect.expiry = Effect.Expiry.ROUND_REACHED
		effect.value = Concentration.end_round(state, spell.concentration_rounds)
	var events := Effects.apply_effect(state, effect)
	if spell.save_effect == Effect.PARALYZED:
		target.reaction_available = false
		events.append_array(Concentration.lose(state, target, ConcentrationLostEvent.DOWN))
		events.append_array(TurnUndeadAction.end_from(state, target))
	events.append_array(state.check_end())
	return events


## Début du tour de `combatant` : sous le coup d'une Injonction, il se jette
## à plat ventre et son tour finit aussitôt (les règles de fin de tour
## s'appliquent, puis le tour passe). À terre et inconscient, il ne peut
## plus obéir : l'ordre se perd. Sans injonction, rien.
static func start_turn(state: CombatState, combatant: Combatant, dice: Dice) -> Array[CombatEvent]:
	var command := Effects.effect_on(state, combatant, Effect.COMMANDED)
	if command == null:
		return []
	Effects.remove(state, command)
	if combatant.is_down():
		return []
	assert(state.pending == null, "Injonction : une décision attend encore au début du tour.")
	var events: Array[CombatEvent] = [EffectEndedEvent.new(combatant, Effect.COMMANDED)]
	if not Effects.has_effect(state, combatant, Effect.PRONE):
		events.append_array(
			Effects.apply_effect(state, Effect.new(Effect.PRONE, combatant, combatant, Effect.Expiry.UNTIL_REMOVED))
		)
	events.append_array(state.advance_turn(dice))
	return events


## Fin du tour de `combatant` : paralysé par Immobilisation de personne, il
## refait sa sauvegarde de Sagesse ; réussie, le sort cesse pour lui.
## `then` est la suite du changement de tour : Callable(dice: Dice) ->
## Array[CombatEvent].
static func end_turn(state: CombatState, combatant: Combatant, then: Callable, dice: Dice) -> Array[CombatEvent]:
	var held := Effects.effect_on(state, combatant, Effect.PARALYZED)
	if held == null:
		return then.call(dice)
	assert(dice != null, "Immobilisation de personne : il faut des dés pour changer de tour.")
	var caster := held.source
	var after := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		var events: Array[CombatEvent] = []
		if success:
			Effects.remove(state, held)
			events.append(EffectEndedEvent.new(combatant, Effect.PARALYZED))
		events.append_array(then.call(next_dice))
		return events
	return SavingThrows.roll(
		state, combatant, Abilities.Ability.WISDOM, AreaSpells.save_dc(state, caster), REASON, caster, after, dice
	)
