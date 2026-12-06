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
const RESPONSES: Array[StringName] = [
	AttackAction.ID,
	MoveAction.ID,
	StandardAction.DASH,
	StandardAction.DISENGAGE,
	StandardAction.DODGE,
	SearchAction.ID,
	HideAction.ID,
	HelpAction.ID,
	StudyAction.ID,
	InfluenceAction.ID,
	MagicAction.ID,
	InteractAction.ID,
	EscapeGrappleAction.ID,
]

## Réponses qui se jouent en se déplaçant : la case se choisit au
## déclencheur (voir ReadiedPlan.move_to).
const MOVES: Array[StringName] = [MoveAction.ID, StandardAction.DASH, StandardAction.DISENGAGE]

## Déclencheurs.
const ADJACENT := &"adjacent"
const IN_RANGE := &"in_range"
const APPEARS := &"appears"
const TRIGGERS: Array[StringName] = [ADJACENT, IN_RANGE, APPEARS]

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "ready"

var response: StringName
var trigger: StringName
## Arme de l'attaque préparée et de « à portée » ; par défaut, la première
## arme de corps à corps, sinon la frappe à mains nues.
var weapon: WeaponDef
## Agripper ou Pousser avec la frappe à mains nues (voir ReadiedPlan).
var unarmed_mode: StringName
## Magie préparée (SRD « When you Ready a spell, you cast it as normal
## (expending any resources used to cast it) but hold its energy ») : les
## charges de la baguette, dépensées tout de suite ; la Concentration garde
## le sort (voir Concentration).
var charges: int = 0


func _init(
	p_actor: Combatant,
	p_response: StringName,
	p_trigger: StringName,
	p_weapon: WeaponDef = null,
	p_unarmed_mode: StringName = &"",
	p_charges: int = 0
) -> void:
	super(p_actor)
	response = p_response
	trigger = p_trigger
	charges = p_charges
	weapon = p_weapon
	if weapon == null:
		weapon = p_actor.melee_weapon() if p_actor.melee_weapon() != null else WeaponDef.unarmed_strike()
	unarmed_mode = p_unarmed_mode if weapon.is_unarmed() else &""


## Réponses que `actor` peut préparer maintenant, dans l'ordre de RESPONSES :
## Se libérer seulement s'il est agrippé, Magie seulement avec une baguette
## qui a encore des charges.
static func available_responses(state: CombatState, actor: Combatant) -> Array[StringName]:
	var found: Array[StringName] = []
	var wand := MagicAction.magic_item_of(actor)
	for id in RESPONSES:
		if id == EscapeGrappleAction.ID and not Grappling.is_grappled(state, actor):
			continue
		if id == MagicAction.ID and (wand == null or actor.quantity_of(wand.id) <= 0):
			continue
		found.append(id)
	return found


func _cost(_state: CombatState) -> Cost:
	return Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if state.action_used:
		return ACTION_ALREADY_USED
	if not RESPONSES.has(response) or not TRIGGERS.has(trigger):
		return INVALID_CHOICE
	if not weapon.is_unarmed() and not actor.items.has(weapon):
		return NO_WEAPON
	if response == MagicAction.ID:
		return _validate_magic(state)
	return &""


## Magie préparée : lancer le sort maintenant, comme l'action Magie (la
## baguette en main ou sortie par l'interaction gratuite, assez de charges).
func _validate_magic(state: CombatState) -> StringName:
	var item := MagicAction.magic_item_of(actor)
	if item == null:
		return NO_WEAPON
	if charges < 1 or charges > item.max_charges_per_use:
		return INVALID_CHOICE
	if actor.quantity_of(item.id) < charges:
		return NO_USES_LEFT
	return MagicAction.hands_reason_for(state, actor, item)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	state.action_used = true
	var plan := ReadiedPlan.new(actor, response, trigger, weapon, unarmed_mode)
	var events: Array[CombatEvent] = []
	if response == MagicAction.ID:
		var item := MagicAction.magic_item_of(actor)
		plan.charges = charges
		plan.item = item
		events.append_array(MagicAction.draw_if_needed(state, actor, item))
		events.append(MagicAction.spend_charges(state, actor, item, charges, dice))
	events.append_array(Ready.ready(state, plan))
	if response == MagicAction.ID:
		Effects.add_effect(state, Effect.new(Effect.CONCENTRATING, actor, actor, Effect.Expiry.START_OF_SOURCE_TURN))
	return events


func to_dict() -> Dictionary:
	var entry := {
		"type": RECORD,
		"response": str(response),
		"trigger": str(trigger),
		"weapon": str(weapon.id),
		"mode": str(unarmed_mode),
	}
	if charges > 0:
		entry["charges"] = charges
	return entry


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var record_response: Variant = entry.get("response")
	var record_trigger: Variant = entry.get("trigger")
	var ready_weapon := RecordFields.weapon(actor, entry.get("weapon"))
	var record_mode: Variant = entry.get("mode", "")
	if (
		typeof(record_response) != TYPE_STRING
		or typeof(record_trigger) != TYPE_STRING
		or ready_weapon == null
		or typeof(record_mode) != TYPE_STRING
	):
		return null
	var ready_charges: Variant = entry.get("charges", 0)
	if not RecordFields.is_whole_number(ready_charges):
		return null
	return ReadyAction.new(
		actor,
		StringName(record_response),
		StringName(record_trigger),
		ready_weapon,
		StringName(record_mode),
		int(ready_charges)
	)
