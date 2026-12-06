## Ordre d'initiative : d20 + bonus d'initiative de la fiche, du plus haut au
## plus bas. Les jets sont lancés par CombatState, avec l'avantage (caché,
## donc Invisible) ou le désavantage (surpris) de certains combattants.
##
## Égalité (SRD « Ties ») : entre un monstre et un personnage, le MJ décide,
## et le jeu fait passer le personnage d'abord (docs/rules-deviations.md,
## décisions de MJ) ; entre personnages, le joueur choisit ensuite (voir
## InitiativeTieWindow) ; sinon, l'ordre de la liste fournie.
class_name Initiative
extends RefCounted


## Classe des jets d'initiative : du plus haut total au plus bas.
static func sort(entries: Array[InitiativeEntry]) -> Array[InitiativeEntry]:
	entries = entries.duplicate()
	# sort_custom n'est pas un tri stable : on garde la position d'origine
	# pour départager deux combattants du même camp à égalité.
	var original_index: Dictionary[InitiativeEntry, int] = {}
	for i in entries.size():
		original_index[entries[i]] = i

	entries.sort_custom(
		func(a: InitiativeEntry, b: InitiativeEntry) -> bool:
			if a.total() != b.total():
				return a.total() > b.total()
			var a_is_player := a.combatant.side == Combatant.Side.PLAYER
			var b_is_player := b.combatant.side == Combatant.Side.PLAYER
			if a_is_player != b_is_player:
				return a_is_player
			return original_index[a] < original_index[b]
	)
	return entries
