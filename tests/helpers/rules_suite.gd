## Suite de base des tests de règles : l'état du combat, des dés truqués et
## les gestes communs (jouer une action valide, finir les tours, chercher un
## événement). Les suites de tests/rules/ qui jouent un combat en héritent,
## comme celles de la scène héritent de combat_scene_suite.gd. Chacune garde
## sa mise en place (`_fight`, `_start`) : elle dépend de ce qu'elle teste.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

## Le combat de la suite, que `_run` et `_end_turns_until` font avancer.
var _state: CombatState


## Dés truqués qui rendent ces valeurs, dans l'ordre.
func _dice(values: Array) -> FixedDice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


## Joue une action dans `_state` ; elle doit être valide. `rolls` : les dés
## qu'elle lance.
func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	return _run_on(_state, action, rolls)


## Comme `_run`, dans un autre combat que celui de la suite.
func _run_on(state: CombatState, action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(state)).is_empty()
	return action.execute(state, _dice(rolls))


## Finit les tours jusqu'à celui de `who` (rien si c'est déjà le sien).
func _end_turns_until(who: Combatant) -> void:
	while _state.active() != who:
		_run(EndTurnAction.new(_state.active()))


func _has_event(events: Array[CombatEvent], script: Script) -> bool:
	return events.any(func(event: CombatEvent) -> bool: return event.get_script() == script)
