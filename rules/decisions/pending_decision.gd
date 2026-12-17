## Une décision attendue d'un combattant au milieu d'une action : réagir à
## un ennemi qui s'éloigne, relancer un dé raté… Tant qu'elle est ouverte
## (CombatState.pending), l'action en cours est suspendue et seules les
## actions qui y répondent sont possibles (voir Action.answers).
class_name PendingDecision
extends RefCounted

## Combattant qui doit décider.
var decider: Combatant


## La réponse sans rien demander : refuser, laisser passer, ou le choix qui
## ne change rien. Chaque fenêtre la redéfinit ; le simulateur s'en sert
## quand une réponse de l'IA est refusée, pour ne jamais rester bloqué.
func decline() -> Action:
	return null


## Ce que l'IA répond (EnemyAI.decide). Par défaut : décliner.
func ai_answer(_state: CombatState) -> Action:
	return decline()


## Vrai si le jeu peut répondre à la place du joueur, quand il lui demande
## de décider pour lui (réglage « Choix pendant les jets ») ; faux si la question
## se pose toujours.
func has_automatic_answer() -> bool:
	return false


## La réponse donnée à la place du joueur. Seulement pour une fenêtre qui
## a une réponse automatique.
func automatic_answer() -> Action:
	return decline()
