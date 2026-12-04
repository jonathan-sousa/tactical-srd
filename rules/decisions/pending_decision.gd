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


## Réglage d'options qui peut répondre à la place du joueur (clé de
## Settings), vide si la question se pose toujours.
func choice_key() -> String:
	return ""


## La réponse que donne ce réglage : `always` pour « toujours », faux pour
## « jamais ». Seulement pour une fenêtre qui a un `choice_key`.
func automatic_answer(_always: bool) -> Action:
	return decline()
