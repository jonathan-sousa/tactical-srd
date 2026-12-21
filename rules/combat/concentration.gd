## Concentration (SRD « Concentration ») : garder un sort actif. Deux sorts
## la demandent : un sort préparé (action Préparer avec Magie), gardé
## jusqu'au début de son prochain tour (« which you can maintain up to the
## start of your next turn »), et un sort à Concentration (Bénédiction,
## Bouclier de la foi, SpellDef.concentration_rounds), gardé jusqu'à sa durée. Elle cesse :
## - « Another Concentration Effect » : en lançant un autre sort qui la
##   demande, ou en préparant un sort ;
## - « Damage. If you take damage, you must succeed on a Constitution saving
##   throw to maintain Concentration. The DC equals 10 or half the damage
##   taken (round down), whichever number is higher, up to a maximum DC of
##   30. » ;
## - « Incapacitated or Dead » : quand on tombe inconscient ou meurt ;
## - à la fin de sa durée (Effect.CONCENTRATING expire).
## Brisée, le sort se dissipe : l'action préparée disparaît, ou les effets du
## sort sur ses cibles (EFFECTS) prennent fin.
class_name Concentration
extends RefCounted

## Raison de la sauvegarde de Constitution (SavingThrowRolledEvent.reason).
const REASON := &"concentration"
## Effets qui durent tant que dure la Concentration de leur `source`.
const EFFECTS: Array[StringName] = [
	Effect.BLESSED, Effect.SHIELD_OF_FAITH, Effect.DROWSY, Effect.ASLEEP, Effect.PARALYZED
]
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


## `caster` commence à se concentrer sur `spell` (nul pour un sort préparé,
## gardé jusqu'au début de son prochain tour) pendant `rounds` rounds : une
## Concentration en cours cesse d'abord.
static func begin(state: CombatState, caster: Combatant, spell: SpellDef, rounds: int) -> Array[CombatEvent]:
	var events := lose(state, caster, ConcentrationLostEvent.REPLACED)
	var effect: Effect
	if rounds > 0:
		effect = Effect.new(Effect.CONCENTRATING, caster, caster, Effect.Expiry.ROUND_REACHED, end_round(state, rounds))
	else:
		effect = Effect.new(Effect.CONCENTRATING, caster, caster, Effect.Expiry.START_OF_SOURCE_TURN)
	effect.spell = spell
	Effects.add_effect(state, effect)
	return events


## Le round où finit une Concentration de `rounds` rounds commencée
## maintenant (au début du tour du lanceur ; voir Effects.expire_rounds).
static func end_round(state: CombatState, rounds: int) -> int:
	return state.round + rounds


## La Concentration cesse : le sort préparé se dissipe, ou les effets du sort
## sur ses cibles prennent fin.
static func lose(state: CombatState, combatant: Combatant, reason: StringName) -> Array[CombatEvent]:
	var concentrating := Effects.effect_on(state, combatant, Effect.CONCENTRATING)
	if concentrating == null:
		return []
	Effects.remove_effect(state, combatant, Effect.CONCENTRATING)
	if concentrating.spell == null:
		Ready.clear_readied(state, combatant)
	var events: Array[CombatEvent] = [ConcentrationLostEvent.new(combatant, reason, concentrating.spell)]
	for effect: Effect in state.effects.duplicate():
		if effect.source == combatant and EFFECTS.has(effect.id):
			Effects.remove(state, effect)
			events.append(EffectEndedEvent.new(effect.target, effect.id))
	return events


static func _then(then: Callable, events: Array[CombatEvent], dice: Dice) -> Array[CombatEvent]:
	if then.is_valid():
		events.append_array(then.call(dice))
	return events
