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

## Identifiants des boutons et du journal ; aussi la raison du jet de
## sauvegarde de la cible (SavingThrowRolledEvent.reason).
const GRAPPLE_ID := &"grapple"
const SHOVE_ID := &"shove"
## Identifiant de chaque mode.
const MODE_IDS: Dictionary[UnarmedStrikeAction.Mode, StringName] = {
	UnarmedStrikeAction.Mode.GRAPPLE: GRAPPLE_ID,
	UnarmedStrikeAction.Mode.SHOVE: SHOVE_ID,
}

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


## Le mode d'une option à mains nues, d'après son identifiant (GRAPPLE_ID
## ou SHOVE_ID).
static func mode_of(id: StringName) -> Mode:
	return Mode.GRAPPLE if id == GRAPPLE_ID else Mode.SHOVE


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
	if not opportunity and _is_action_spent(state):
		return ACTION_ALREADY_USED
	var actual_target := _target(state)
	if actual_target == null:
		return NO_TARGET
	if actual_target.side == actor.side:
		return TARGET_NOT_ENEMY
	if actual_target.dead:
		return TARGET_DEAD
	if Stealth.is_hidden_from(state, actual_target, actor):
		return NO_TARGET
	if Conditions.is_charmed_by(state, actor, actual_target):
		return CHARMED_BY_TARGET
	# Au contact, la ligne de vue est toujours dégagée (voir LineOfSight) :
	# rien à vérifier de plus.
	if GridPathfinder.chebyshev(actor.cell, actual_target.cell) > 1:
		return TARGET_OUT_OF_REACH
	if actual_target.definition.size > actor.definition.size + 1:
		return TARGET_TOO_LARGE
	if mode == Mode.GRAPPLE:
		if Grappling.grappled_by(state, actor).has(actual_target):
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
	var actual_target := _target(state)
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
	var ability := SavingThrows.choice(state, actual_target, save_dc)
	var reason := MODE_IDS[mode]
	var after := func(success: bool, next_dice: Dice) -> Array[CombatEvent]:
		return _after_save(state, actual_target, success, save_dc, window, next_dice)
	events.append_array(SavingThrows.roll(state, actual_target, ability, save_dc, reason, actor, after, dice))
	return events


# La sauvegarde est jouée : la prise ou la poussée, puis le déplacement
# suspendu reprend (attaque d'opportunité), s'il le peut encore.
func _after_save(
	state: CombatState, actual_target: Combatant, success: bool, save_dc: int, window: ReactionWindow, _dice: Dice
) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	if not success:
		if mode == Mode.GRAPPLE:
			events.append_array(
				Effects.apply_effect(
					state, Effect.new(Effect.GRAPPLED, actual_target, actor, Effect.Expiry.UNTIL_REMOVED, save_dc)
				)
			)
		else:
			var cell := Grappling.push_cell(state, actor, actual_target)
			if cell != CombatState.NO_CELL:
				# Repousser ou mettre à terre : l'attaquant choisit.
				state.pending = ShoveWindow.new(actor, actual_target, cell, window)
				return events
			events.append_array(Grappling.knock_prone(state, actual_target))
	events.append_array(Movement.resume_movement(state, window))
	return events


func to_dict() -> Dictionary:
	var entry := {"type": RECORD, "mode": MODE_NAMES.find_key(mode), "reaction": opportunity}
	if not opportunity:
		entry["cell"] = RecordFields.cell_to_array(target.cell)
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
	var actual_target := RecordFields.combatant_at(state, entry.get("cell"))
	return UnarmedStrikeAction.new(actor, actual_target, MODE_NAMES[record_mode]) if actual_target != null else null
