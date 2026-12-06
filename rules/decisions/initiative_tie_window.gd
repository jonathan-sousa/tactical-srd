## Égalité d'initiative entre personnages du joueur (SRD « Ties » : « the
## players decide the order among tied characters »). Le joueur choisit qui
## joue en premier parmi `tied`, puis parmi ceux qui restent, et ainsi de
## suite ; chaque égalité est posée à son tour. Entre un monstre et un personnage, le MJ
## décide : le jeu fait passer le personnage d'abord (voir Initiative).
class_name InitiativeTieWindow
extends PendingDecision

## Personnages à égalité, dans l'ordre actuel.
var tied: Array[Combatant] = []
## Rang d'initiative qui suit le groupe à égalité : la prochaine égalité se
## cherche à partir de là.
var after_group: int = 0


func _init(p_tied: Array[Combatant], p_after_group: int = 0) -> void:
	tied = p_tied
	after_group = p_after_group
	decider = p_tied[0]


## Première égalité entre au moins deux personnages du joueur à partir du
## rang `from`, ou `null`.
static func open(state: CombatState, from: int = 0) -> InitiativeTieWindow:
	var entries := state.initiative
	var i := from
	while i < entries.size():
		var group: Array[Combatant] = []
		var j := i
		while j < entries.size() and entries[j].total() == entries[i].total():
			if entries[j].combatant.side == Combatant.Side.PLAYER:
				group.append(entries[j].combatant)
			j += 1
		if group.size() > 1:
			return InitiativeTieWindow.new(group, j)
		i = j
	return null


## Question suivante, une fois `first` placé devant les autres : l'ordre de
## ceux qui restent s'ils sont encore plusieurs, sinon la prochaine égalité,
## ou `null`.
func next(state: CombatState, first: Combatant) -> InitiativeTieWindow:
	var rest := tied.filter(func(combatant: Combatant) -> bool: return combatant != first)
	if rest.size() > 1:
		return InitiativeTieWindow.new(rest, after_group)
	return open(state, after_group)


## Sans rien demander, et pour l'IA : laisser l'ordre tel quel.
func decline() -> Action:
	return OrderInitiativeAction.new(decider, tied[0])
