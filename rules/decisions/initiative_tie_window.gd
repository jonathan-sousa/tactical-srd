## Égalité d'initiative entre personnages du joueur (SRD « Ties » : « the
## players decide the order among tied characters »). Le joueur choisit qui
## joue en premier parmi `tied`. Entre un monstre et un personnage, le MJ
## décide : le jeu fait passer le personnage d'abord (voir Initiative).
class_name InitiativeTieWindow
extends PendingDecision

## Personnages à égalité, dans l'ordre actuel.
var tied: Array[Combatant] = []


func _init(p_tied: Array[Combatant]) -> void:
	tied = p_tied
	decider = p_tied[0]


## Première égalité entre au moins deux personnages du joueur, ou `null`.
static func open(state: CombatState) -> InitiativeTieWindow:
	var entries := state.initiative
	var i := 0
	while i < entries.size():
		var group: Array[Combatant] = []
		var j := i
		while j < entries.size() and entries[j].total == entries[i].total:
			if entries[j].combatant.side == Combatant.Side.PLAYER:
				group.append(entries[j].combatant)
			j += 1
		if group.size() > 1:
			return InitiativeTieWindow.new(group)
		i = j
	return null


## Sans rien demander, et pour l'IA : laisser l'ordre tel quel.
func decline() -> Action:
	return OrderInitiativeAction.new(decider, tied[0])
