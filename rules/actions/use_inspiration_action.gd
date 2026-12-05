## Dépense l'Inspiration héroïque pour relancer un dé :
## - un d20 (attaque, test, jet contre la mort, initiative) : avec avantage
##   ou désavantage, le SRD ne permet de relancer qu'un des deux dés, on
##   relance le plus bas, le seul qui peut améliorer le résultat ;
## - un dé de dégâts : le plus bas des dés de l'arme, pour la même raison.
## Le test ou l'attaque reprend ensuite.
class_name UseInspirationAction
extends Action

const ID := &"use_inspiration"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "use_inspiration"


func answers() -> Script:
	return InspirationWindow


# Le jet contre la mort se relance à 0 PV, inconscient.
func is_usable_while_incapacitated() -> bool:
	return true


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as InspirationWindow
	state.pending = null
	actor.spend_use(Feature.HEROIC_INSPIRATION)
	if window.test == null:
		var change := AttackResolver.reroll_lowest_damage_die(window.damage, dice)
		var damage_events: Array[CombatEvent] = [InspirationUsedEvent.new(actor, change[0], change[1])]
		damage_events.append_array(window.resume_damage.call(dice))
		return damage_events
	var test := window.test
	test.inspiration_used = true
	var swap := test.reroll_lowest(dice)
	var events: Array[CombatEvent] = [InspirationUsedEvent.new(actor, swap[0], swap[1])]
	events.append_array(state.continue_test(test, dice))
	return events


func to_record() -> Dictionary:
	return {"type": RECORD}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(_state: CombatState, actor: Combatant, _entry: Dictionary) -> Action:
	return UseInspirationAction.new(actor)
