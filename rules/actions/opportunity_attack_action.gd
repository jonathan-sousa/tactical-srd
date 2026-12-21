## Réaction : attaque d'opportunité contre le combattant qui quitte
## l'allonge (SRD « Opportunity Attacks » : « make one melee attack with a
## weapon or an Unarmed Strike »). Une attaque au corps à corps, avec l'arme
## choisie, juste avant qu'il ne parte ; puis son déplacement reprend s'il
## tient encore debout.
##
## Une réaction ne fait pas partie de l'action Attaque : l'arme doit déjà
## être en main (voir OpportunityAttacks.opportunity_weapons). La frappe à mains
## nues, elle, est toujours possible ; Agripper et Pousser en attaque
## d'opportunité : UnarmedStrikeAction.reaction.
class_name OpportunityAttackAction
extends Action

const ID := &"opportunity_attack"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "opportunity_attack"

## Arme de corps à corps choisie (ou la frappe à mains nues). Par défaut, la
## première arme de corps à corps en main ou naturelle ; sans elle, la frappe à
## mains nues, sauf pour un monstre (voir OpportunityAttacks.opportunity_weapon).
var weapon: WeaponDef


func _init(p_actor: Combatant, p_weapon: WeaponDef = null) -> void:
	super(p_actor)
	weapon = p_weapon
	if weapon == null:
		for candidate in p_actor.melee_weapons():
			if p_actor.held.has(candidate) or candidate.natural:
				weapon = candidate
				break
	if weapon == null and not p_actor.definition.monster:
		weapon = WeaponDef.unarmed_strike()


func answers() -> Script:
	return ReactionWindow


func _cost(_state: CombatState) -> Cost:
	return Cost.REACTION


func _validate(state: CombatState) -> StringName:
	if weapon == null or not OpportunityAttacks.opportunity_weapons(state, actor).has(weapon):
		return NO_WEAPON
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReactionWindow
	state.pending = null
	actor.reaction_available = false
	return AttackSequence.begin(state, actor, window.mover, weapon, dice, true, window)


func to_dict() -> Dictionary:
	return {"type": RECORD, "weapon": str(weapon.id)}


## Relit un choix enregistré par `to_dict` ; `null` si l'entrée est
## invalide.
static func from_dict(_state: CombatState, actor: Combatant, entry: Dictionary) -> Action:
	# `weapon` : absent avant la v3, la première arme de corps à corps.
	if not entry.has("weapon"):
		return OpportunityAttackAction.new(actor)
	var reaction_weapon := RecordFields.weapon(actor, entry.get("weapon"))
	return OpportunityAttackAction.new(actor, reaction_weapon) if reaction_weapon != null else null
