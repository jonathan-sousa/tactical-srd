## Sorts où une créature visée fait un jet de sauvegarde (SRD 5.2.1 « Saving
## Throws ») : Flamme sacrée (« The target must succeed on a Dexterity
## saving throw or take 1d8 Radiant damage. The target gains no benefit from
## Half Cover or Three-Quarters Cover for this save »).
##
## La cible est une créature que le lanceur voit, à portée. Elle fait sa
## sauvegarde contre le DD des sorts du lanceur, sans abri ; ratée, elle
## subit les dégâts, réussie, rien (pas de moitié, contrairement à un sort
## de zone). Un seul sort l'utilise aujourd'hui : ces deux règles sont les
## siennes.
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
	if not Targeting.can_see(state, caster, target):
		return Action.TARGET_NOT_VISIBLE
	if Targeting.distance_feet(caster, target) > spell.range_feet:
		return Action.TARGET_OUT_OF_RANGE
	return &""


## Chance que `target` rate sa sauvegarde, de 0.0 à 1.0.
static func fail_chance(state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant) -> float:
	return 1.0 - SavingThrows.success_chance(state, target, spell.save_ability, AreaSpells.save_dc(state, caster))


## Le sort part : la sauvegarde, puis les dégâts si elle est ratée, et la
## fin du combat s'il est fini.
static func cast(
	state: CombatState, caster: Combatant, spell: SpellDef, target: Combatant, dice: Dice
) -> Array[CombatEvent]:
	var dc := AreaSpells.save_dc(state, caster)
	var events: Array[CombatEvent] = [SaveSpellCastEvent.new(caster, spell, target, dc)]
	var then := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		if success:
			var none: Array[CombatEvent] = []
			return none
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
