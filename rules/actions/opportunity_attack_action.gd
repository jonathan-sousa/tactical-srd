## Réaction : attaque d'opportunité contre le combattant qui quitte
## l'allonge (SRD « Opportunity Attacks » : « make one melee attack with a
## weapon or an Unarmed Strike »). Une attaque au corps à corps, avec l'arme
## choisie, juste avant qu'il ne parte ; puis son déplacement reprend s'il
## tient encore debout.
##
## Écart (docs/rules-deviations.md) : pas de frappe à mains nues.
class_name OpportunityAttackAction
extends Action

## Arme de corps à corps choisie. Par défaut, la première de la fiche.
var weapon: WeaponDef


func _init(p_actor: Combatant, p_weapon: WeaponDef = null) -> void:
	super(p_actor)
	weapon = p_weapon if p_weapon != null else p_actor.melee_weapon()


func answers() -> Script:
	return ReactionWindow


func _validate(_state: CombatState) -> StringName:
	if weapon == null or not actor.melee_weapons().has(weapon):
		return NO_WEAPON
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReactionWindow
	state.pending = null
	actor.reaction_available = false
	return AttackSequence.begin(state, actor, window.mover, weapon, dice, true, window)
