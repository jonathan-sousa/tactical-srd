## Fenêtre de réaction : un déplacement est suspendu parce qu'il ferait
## sortir `mover` de l'allonge de `reactor`, qui peut faire une attaque
## d'opportunité (SRD : « right before the creature leaves your reach »).
##
## Tant qu'elle est ouverte, seules les actions de réaction de `reactor` sont
## possibles. Une fois la réaction décidée, le déplacement reprend sur
## `remaining_path`.
class_name ReactionWindow
extends PendingDecision

## Réglage d'options qui répond à cette question (Settings), écrit dans
## le fichier des options.
const CHOICE_KEY := "opportunity_attack"

var reactor: Combatant
var mover: Combatant
## Cases qu'il reste à parcourir, la prochaine en premier.
var remaining_path: Array[Vector2i] = []
## Combattants déjà sollicités pour le pas en cours : ils ne le sont pas une
## seconde fois quand le déplacement reprend.
var asked: Array[Combatant] = []
## Case de `mover` quand la fenêtre s'est ouverte, et s'il rampait : une
## réaction qui le repousse, le met à terre ou l'agrippe arrête le trajet
## prévu (voir Movement.resume_movement).
var origin: Vector2i
var crawling: bool = false
## Le déplacement dépense-t-il celui du tour ? Pas pour un déplacement
## préparé, joué pendant le tour d'un autre.
var spend_movement: bool = true


func _init(
	p_reactor: Combatant, p_mover: Combatant, p_remaining_path: Array[Vector2i], p_asked: Array[Combatant]
) -> void:
	reactor = p_reactor
	decider = p_reactor
	mover = p_mover
	remaining_path = p_remaining_path
	asked = p_asked
	origin = p_mover.position


func decline() -> Action:
	return DeclineReactionAction.new(decider)


## L'IA saisit toujours l'occasion avec sa première arme de corps à corps en
## main, jamais à mains nues.
func ai_answer(_state: CombatState) -> Action:
	var reaction := OpportunityAttackAction.new(decider)
	if reaction.weapon == null or reaction.weapon.is_unarmed():
		return decline()
	return reaction


func choice_key() -> String:
	return CHOICE_KEY


func automatic_answer(always: bool) -> Action:
	return OpportunityAttackAction.new(decider) if always else decline()
