## Savage Attacker : garde l'un des deux jets de dégâts (`index` 0 ou 1).
## L'attaque reprend avec ce jet.
class_name KeepDamageRollAction
extends Action

var index: int


func _init(p_actor: Combatant, p_index: int) -> void:
	super(p_actor)
	index = p_index


func answers() -> Script:
	return SavageAttackerWindow


func _validate(_state: CombatState) -> StringName:
	return &"" if index == 0 or index == 1 else NO_TARGET


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as SavageAttackerWindow
	state.pending = null
	window.result.discarded_damage_roll = window.rolls[1 - index]
	return window.resume.call(window.rolls[index], dice)
