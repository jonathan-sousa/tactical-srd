## Action Chercher (SRD « Search ») : test de Sagesse (Perception) pour
## trouver une créature cachée. Chaque ennemi caché dont le jet de
## Discrétion est atteint est trouvé : il n'est plus caché ni invisible.
class_name SearchAction
extends Action

const ID := &"search"


func _validate(state: CombatState) -> StringName:
	if _action_spent(state):
		return ACTION_ALREADY_USED
	if state.hidden_enemies_of(actor).is_empty():
		return NOTHING_TO_SEARCH
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var bonus := actor.definition.skill_bonus(CharacterDef.PERCEPTION)
	# Le test réussit s'il trouve au moins un caché : le DD le plus bas.
	var lowest_dc := 0
	for enemy in state.hidden_enemies_of(actor):
		var enemy_dc := state.hide_dc(enemy)
		lowest_dc = enemy_dc if lowest_dc == 0 else mini(lowest_dc, enemy_dc)
	var test := D20Test.new(
		actor, D20Test.Kind.ABILITY_CHECK, D20Test.PERCEPTION, Dice.RollMode.NORMAL, bonus, lowest_dc
	)
	test.finish = func(roll: D20Roll, _dice: Dice) -> Array[CombatEvent]:
		var event := SearchedEvent.new(actor, roll.natural, bonus)
		event.lucky = roll.luck_rerolls > 0
		var events: Array[CombatEvent] = [event]
		for enemy in state.hidden_enemies_of(actor):
			var dc := state.hide_dc(enemy)
			if event.total >= dc:
				event.found.append(enemy)
				event.found_dcs.append(dc)
				events.append_array(state.reveal(enemy, RevealedEvent.FOUND))
		return events
	return state.roll_test(test, dice)
