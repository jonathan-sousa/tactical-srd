## Concentration (SRD « Concentration ») : garder un sort préparé (action
## Préparer avec Magie). Elle cesse :
## - « Damage. If you take damage, you must succeed on a Constitution saving
##   throw to maintain Concentration. The DC equals 10 or half the damage
##   taken (round down), whichever number is higher, up to a maximum DC of
##   30. » ;
## - « Incapacitated or Dead » : quand on tombe inconscient ou meurt ;
## - au début de son prochain tour, pour un sort préparé (« which you can
##   maintain up to the start of your next turn », voir Effect.CONCENTRATING).
## Brisée, le sort préparé se dissipe : l'action préparée disparaît.
class_name Concentration
extends RefCounted

const MIN_DC := 10
const MAX_DC := 30

## DD de la sauvegarde après `damage` dégâts (la moitié, arrondie vers le
## bas : division entière voulue).
@warning_ignore("integer_division")
static func save_dc(damage: int) -> int:
	return clampi(damage / 2, MIN_DC, MAX_DC)


## Après des dégâts subis par `target` : s'il se concentre, la Concentration
## cesse s'il est tombé, sinon il fait sa sauvegarde de Constitution (avec
## les dés de l'action en cours).
static func after_damage(state: CombatState, target: Combatant, amount: int) -> Array[CombatEvent]:
	if not Effects.has_effect(state, target, Effect.CONCENTRATING):
		return []
	if target.is_down() or target.is_dead:
		return lose(state, target, ConcentrationLostEvent.DOWN)
	if amount <= 0:
		return []
	var ability := Abilities.Ability.CONSTITUTION
	var bonus := target.definition.saving_throw_bonus(ability)
	var dc := save_dc(amount)
	var test := D20Test.new(
		target, D20Test.Kind.SAVING_THROW, D20Test.CONSTITUTION_SAVE, Dice.RollMode.NORMAL, bonus, dc
	)
	test.finish = func(roll: D20Roll, _dice: Dice) -> Array[CombatEvent]:
		var success := roll.natural + bonus >= dc
		var event := ConcentrationSaveEvent.new(target, roll.natural, bonus, dc, success)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		if not success:
			events.append_array(lose(state, target, ConcentrationLostEvent.DAMAGE))
		return events
	return state.roll_test(test, state.current_dice)


## La Concentration cesse : le sort préparé se dissipe.
static func lose(state: CombatState, combatant: Combatant, reason: StringName) -> Array[CombatEvent]:
	if not Effects.remove_effect(state, combatant, Effect.CONCENTRATING):
		return []
	Readying.clear_readied(state, combatant)
	return [ConcentrationLostEvent.new(combatant, reason)]
