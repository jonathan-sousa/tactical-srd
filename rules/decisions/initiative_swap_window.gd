## Don Alert (Initiative Swap) : juste après le jet d'initiative, le
## personnage peut échanger son initiative avec celle d'un allié consentant.
## Ni lui ni l'allié ne doivent être neutralisés (Incapacitated).
##
## Dans le jeu, les alliés sont les autres personnages du joueur : ils sont
## toujours consentants. Le premier tour attend la réponse.
class_name InitiativeSwapWindow
extends PendingDecision

## Alliés avec qui l'échange est possible, dans l'ordre d'initiative.
var allies: Array[Combatant] = []


func _init(p_decider: Combatant) -> void:
	decider = p_decider


## Fenêtre d'échange pour `owner` (AlertFeature), avec ses alliés non
## neutralisés, ou `null` s'il n'en a aucun.
static func for_owner(state: CombatState, owner: Combatant) -> InitiativeSwapWindow:
	var window := InitiativeSwapWindow.new(owner)
	for other in state.initiative:
		var ally := other.combatant
		if ally != owner and ally.side == owner.side and not ally.is_down():
			window.allies.append(ally)
	return window if not window.allies.is_empty() else null


func decline() -> Action:
	return DeclineSwapAction.new(decider)


## L'IA laisse passer devant elle le premier allié qui jouait après elle :
## le Guerrier engage, le Roublard frappe ensuite à son côté.
func ai_answer(state: CombatState) -> Action:
	var rank := state.initiative_rank(decider)
	for ally in allies:
		if state.initiative_rank(ally) > rank:
			return SwapInitiativeAction.new(decider, ally)
	return decline()
