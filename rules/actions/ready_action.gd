## Action Préparer (SRD 5.2.1 « Ready ») : on dépense son action pour agir
## plus tard par sa réaction, avant le début de son prochain tour (« First,
## you decide what perceivable circumstance will trigger your Reaction.
## Then, you choose the action you will take in response to that trigger,
## or you choose to move up to your Speed »).
##
## Le déclencheur, au choix (décision de MJ : trois circonstances qu'on
## perçoit sur la grille) :
## - ADJACENT : un ennemi arrive à son contact ;
## - IN_RANGE : un ennemi entre à portée de l'arme choisie (en vue, dans
##   l'allonge ou la portée) ;
## - APPEARS : un ennemi apparaît (sort de sa cachette, entre dans son
##   champ de vision).
## Seul un ennemi qui remplit la condition sans la remplir auparavant
## déclenche (voir ReadiedPlan.seen), jamais pendant son propre tour.
##
## Quand il se produit, le tour en cours s'interrompt juste après (« right
## after the trigger finishes ») : ReadyWindow. Le combattant joue sa
## réponse (TriggerReadiedAction) ou ignore le déclencheur
## (DeclineReadiedAction) et garde son action préparée.
class_name ReadyAction
extends Action

const ID := &"ready"

## Réponses : attaquer (l'action Attaque, une attaque), se déplacer jusqu'à
## sa vitesse, ou une autre action de la barre.
const ATTACK := &"attack"
const MOVE := &"move"
const RESPONSES: Array[StringName] = [
	ATTACK, MOVE, StandardAction.DASH, StandardAction.DISENGAGE, StandardAction.DODGE,
	SearchAction.ID, HideAction.ID, HelpAction.ID, StudyAction.ID, InfluenceAction.ID, InteractAction.ID, EscapeGrappleAction.ID,
]

## Déclencheurs.
const ADJACENT := &"adjacent"
const IN_RANGE := &"in_range"
const APPEARS := &"appears"
const TRIGGERS: Array[StringName] = [ADJACENT, IN_RANGE, APPEARS]

var response: StringName
var trigger: StringName
## Arme de l'attaque préparée et de « à portée » ; par défaut, la première
## arme de corps à corps, sinon la frappe à mains nues.
var weapon: WeaponDef
## Agripper ou Pousser avec la frappe à mains nues (voir ReadiedPlan).
var unarmed_mode: StringName


func _init(p_actor: Combatant, p_response: StringName, p_trigger: StringName, p_weapon: WeaponDef = null, p_unarmed_mode: StringName = &"") -> void:
	super(p_actor)
	response = p_response
	trigger = p_trigger
	weapon = p_weapon
	if weapon == null:
		weapon = p_actor.melee_weapon() if p_actor.melee_weapon() != null else WeaponDef.unarmed_strike()
	unarmed_mode = p_unarmed_mode if weapon.is_unarmed() else &""


func _validate(state: CombatState) -> StringName:
	if state.action_used:
		return ACTION_ALREADY_USED
	if not RESPONSES.has(response) or not TRIGGERS.has(trigger):
		return INVALID_CHOICE
	if not weapon.is_unarmed() and not actor.weapons.has(weapon):
		return NO_WEAPON
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	state.action_used = true
	return state.ready(ReadiedPlan.new(actor, response, trigger, weapon, unarmed_mode))
