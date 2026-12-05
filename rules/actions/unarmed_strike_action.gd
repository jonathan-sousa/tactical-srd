## Frappe à mains nues, options Agripper et Pousser (SRD 5.2.1 « Unarmed
## Strike ») : pas de jet d'attaque, mais un jet de sauvegarde de la cible,
## en Force ou en Dextérité (elle choisit), contre DD 8 + Force + maîtrise.
##
## - Agripper : ratée, la cible a la condition Agrippé (voir Effect.GRAPPLED).
##   Il faut une main libre pour la saisir (« One Grapple per Hand »), et
##   la main reste prise tant que dure la prise.
## - Pousser : ratée, l'attaquant la repousse de 5 ft ou la met à terre
##   (ShoveWindow).
## - Cible à 5 ft, d'au plus une taille de plus que l'attaquant.
##
## L'option Dégâts est une attaque ordinaire : AttackAction ou
## OpportunityAttackAction avec WeaponDef.unarmed_strike().
##
## Pendant l'action Attaque, ou en attaque d'opportunité (« make one melee
## attack with a weapon or an Unarmed Strike ») : agripper un fuyard
## l'arrête net (vitesse 0).
##
## Décision de MJ (docs/rules-deviations.md) : agripper ou pousser fait du
## bruit, un attaquant caché est révélé, comme par une attaque.
class_name UnarmedStrikeAction
extends Action

enum Mode { GRAPPLE, SHOVE }

## Causes du jet de sauvegarde, pour le journal (SavingThrowRolledEvent.cause).
const GRAPPLE_CAUSE := &"grapple"
const SHOVE_CAUSE := &"shove"

## Identifiants des boutons et du journal.
const GRAPPLE_ID := &"grapple"
const SHOVE_ID := &"shove"

const ID := &"unarmed_strike"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "unarmed"
## Noms des modes dans un enregistrement de combat.
const MODE_NAMES: Dictionary[String, UnarmedStrikeAction.Mode] = {
	"grapple": UnarmedStrikeAction.Mode.GRAPPLE,
	"shove": UnarmedStrikeAction.Mode.SHOVE,
}

## Cible désignée ; pour une réaction, celui qui s'éloigne (voir `_target`).
var target: Combatant
var mode: Mode
## Attaque d'opportunité plutôt qu'une attaque de l'action Attaque.
var opportunity: bool = false


func _init(p_actor: Combatant, p_target: Combatant, p_mode: Mode) -> void:
	super(p_actor)
	target = p_target
	mode = p_mode


## En attaque d'opportunité, contre celui qui quitte l'allonge.
static func reaction(p_actor: Combatant, p_mode: Mode) -> UnarmedStrikeAction:
	var action := UnarmedStrikeAction.new(p_actor, null, p_mode)
	action.opportunity = true
	return action


## DD du jet de sauvegarde et de toute tentative pour se libérer : 8 +
## modificateur de Force + bonus de maîtrise.
static func dc(attacker: Combatant) -> int:
	return 8 + Abilities.modifier(attacker.definition.strength) + attacker.definition.proficiency_bonus


func answers() -> Script:
	return ReactionWindow if opportunity else null


func _target(state: CombatState) -> Combatant:
	if opportunity and state.pending is ReactionWindow:
		return (state.pending as ReactionWindow).mover
	return target


func _cost(_state: CombatState) -> Cost:
	return Cost.REACTION if opportunity else Cost.ACTION


func _validate(state: CombatState) -> StringName:
	if not opportunity and _action_spent(state):
		return ACTION_ALREADY_USED
	var victim := _target(state)
	if victim == null:
		return NO_TARGET
	if victim.side == actor.side:
		return TARGET_NOT_ENEMY
	if victim.dead:
		return TARGET_DEAD
	if Stealth.is_hidden_from(state, victim, actor):
		return NO_TARGET
	if GridPathfinder.chebyshev(actor.position, victim.position) > 1:
		return TARGET_OUT_OF_REACH
	if not Targeting.has_line_of_sight_to(state, actor, victim.position):
		return TARGET_NOT_VISIBLE
	if victim.definition.size > actor.definition.size + 1:
		return TARGET_TOO_LARGE
	if mode == Mode.GRAPPLE:
		if Grappling.grappled_by(state, actor).has(victim):
			return ALREADY_GRAPPLING
		return hands_plan(state).reason
	return &""


## Pour agripper, une main libre : au besoin, une arme rangée avant (voir
## Hands.for_grapple). Pousser ne demande rien.
func hands_plan(state: CombatState) -> HandsPlan:
	if mode == Mode.SHOVE:
		return HandsPlan.new()
	return Hands.for_grapple(state, actor, not opportunity)


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var victim := _target(state)
	var plan := hands_plan(state)
	var window: ReactionWindow = null
	if opportunity:
		window = state.pending as ReactionWindow
		state.pending = null
		actor.reaction_available = false
	else:
		_spend_action(state)
	var events := Hands.apply(state, actor, plan)
	events.append_array(Stealth.reveal(state, actor, CombatantRevealedEvent.ATTACKED))
	var save_dc := dc(actor)
	var ability := SavingThrows.choice(state, victim, save_dc)
	var cause := GRAPPLE_CAUSE if mode == Mode.GRAPPLE else SHOVE_CAUSE
	var after := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		return _after_save(state, victim, success, save_dc, window, next_dice)
	events.append_array(state.roll_saving_throw(victim, ability, save_dc, cause, actor, after, dice))
	return events


# La sauvegarde est jouée : la prise ou la poussée, puis le déplacement
# suspendu reprend (attaque d'opportunité), s'il le peut encore.
func _after_save(
	state: CombatState, victim: Combatant, success: bool, save_dc: int, window: ReactionWindow, _dice: Dice
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if not success:
		if mode == Mode.GRAPPLE:
			events.append_array(
				Effects.apply_effect(
					state, Effect.new(Effect.GRAPPLED, victim, actor, Effect.Expiry.UNTIL_REMOVED, save_dc)
				)
			)
		else:
			var cell := Grappling.push_cell(state, actor, victim)
			if cell != CombatState.NO_CELL:
				# Repousser ou mettre à terre : l'attaquant choisit.
				state.pending = ShoveWindow.new(actor, victim, cell, window)
				return events
			events.append_array(Grappling.knock_prone(state, victim))
	events.append_array(Movement.resume_movement(state, window))
	return events


func to_dict() -> Dictionary:
	var entry := {"type": RECORD, "mode": MODE_NAMES.find_key(mode), "reaction": opportunity}
	if not opportunity:
		entry["cell"] = RecordFields.cell_to_array(target.position)
	return entry


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	var record_mode: Variant = entry.get("mode")
	if (
		typeof(record_mode) != TYPE_STRING
		or not MODE_NAMES.has(record_mode)
		or typeof(entry.get("reaction")) != TYPE_BOOL
	):
		return null
	if entry["reaction"]:
		return UnarmedStrikeAction.reaction(actor, MODE_NAMES[record_mode])
	var victim := RecordFields.combatant_at(state, entry.get("cell"))
	return UnarmedStrikeAction.new(actor, victim, MODE_NAMES[record_mode]) if victim != null else null
