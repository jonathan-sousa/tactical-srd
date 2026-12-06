## Action Chercher (SRD « Search ») : test de Sagesse (Perception) pour
## trouver une créature cachée. Chaque ennemi caché dont le jet de
## Discrétion est atteint est trouvé : il n'est plus caché ni invisible.
class_name SearchAction
extends Action

const ID := &"search"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "search"


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if _is_action_spent(state):
		return ACTION_ALREADY_USED
	if Stealth.hidden_enemies_of(state, actor).is_empty():
		return NOTHING_TO_SEARCH
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	_spend_action(state)
	var bonus := actor.definition.skill_bonus(CharacterDef.PERCEPTION)
	# Le test réussit s'il trouve au moins un caché : le DD le plus bas.
	var lowest_dc := 0
	for enemy in Stealth.hidden_enemies_of(state, actor):
		var enemy_dc := Stealth.hide_dc(state, enemy)
		lowest_dc = enemy_dc if lowest_dc == 0 else mini(lowest_dc, enemy_dc)
	var test := D20Test.new(
		actor, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, bonus, lowest_dc
	)
	test.finish = func(rolled: D20Test, _dice: Dice) -> Array[CombatEvent]:
		var event := SearchAttemptedEvent.new(actor, rolled.roll, bonus)
		event.lucky = rolled.is_lucky()
		var events: Array[CombatEvent] = [event]
		for enemy in Stealth.hidden_enemies_of(state, actor):
			var dc := Stealth.hide_dc(state, enemy)
			if event.total() >= dc:
				event.found.append(enemy)
				event.found_dcs.append(dc)
				events.append_array(Stealth.reveal(state, enemy, CombatantRevealedEvent.FOUND))
		return events
	return D20Tests.roll(state, test, dice)


func to_dict() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return SearchAction.new(actor)
