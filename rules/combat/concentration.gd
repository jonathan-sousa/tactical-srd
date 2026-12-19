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

## Raison de la sauvegarde de Constitution (SavingThrowRolledEvent.reason).
const REASON := &"concentration"
const MIN_DC := 10
const MAX_DC := 30

## DD de la sauvegarde après `damage` dégâts (la moitié, arrondie vers le
## bas : division entière voulue).
@warning_ignore("integer_division")
static func save_dc(damage: int) -> int:
	return clampi(damage / 2, MIN_DC, MAX_DC)


## Après des dégâts subis par `target` : s'il se concentre, la Concentration
## cesse s'il est tombé, sinon il fait sa sauvegarde de Constitution (avec
## les dés de l'action en cours). `then`, s'il est donné, est la suite une
## fois la Concentration réglée : Callable(dice: Dice) -> Array[CombatEvent]
## (une zone d'effet blesse ses créatures l'une après l'autre, et chaque
## sauvegarde peut attendre une décision).
static func after_damage(
	state: CombatState, target: Combatant, amount: int, then: Callable = Callable()
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if not Effects.has_effect(state, target, Effect.CONCENTRATING):
		return _then(then, events, state.current_dice)
	if target.is_down() or target.dead:
		return _then(then, lose(state, target, ConcentrationLostEvent.DOWN), state.current_dice)
	if amount <= 0:
		return _then(then, events, state.current_dice)
	var keep := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		var lost: Array[CombatEvent] = []
		if not success:
			lost = lose(state, target, ConcentrationLostEvent.DAMAGE)
		return _then(then, lost, next_dice)
	return SavingThrows.roll(
		state, target, Abilities.Ability.CONSTITUTION, save_dc(amount), REASON, null, keep, state.current_dice
	)


## La Concentration cesse : le sort préparé se dissipe.
static func lose(state: CombatState, combatant: Combatant, reason: StringName) -> Array[CombatEvent]:
	if not Effects.remove_effect(state, combatant, Effect.CONCENTRATING):
		return []
	Ready.clear_readied(state, combatant)
	return [ConcentrationLostEvent.new(combatant, reason)]


static func _then(then: Callable, events: Array[CombatEvent], dice: Dice) -> Array[CombatEvent]:
	if then.is_valid():
		events.append_array(then.call(dice))
	return events
