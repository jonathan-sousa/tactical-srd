## Réaction : attaque d'opportunité contre le combattant qui quitte
## l'allonge (SRD « Opportunity Attacks » : « make one melee attack with a
## weapon or an Unarmed Strike »). Une attaque au corps à corps, avec l'arme
## choisie, juste avant qu'il ne parte ; puis son déplacement reprend s'il
## tient encore debout.
##
## Une réaction ne fait pas partie de l'action Attaque : l'arme doit déjà
## être en main (voir CombatState.opportunity_weapons).
##
## Écart (docs/rules-deviations.md) : pas de frappe à mains nues.
class_name OpportunityAttackAction
extends Action

## Arme de corps à corps choisie. Par défaut, la première de la fiche.
var weapon: WeaponDef


func _init(p_actor: Combatant, p_weapon: WeaponDef = null) -> void:
	super(p_actor)
	weapon = p_weapon
	if weapon == null:
		for candidate in p_actor.melee_weapons():
			if p_actor.held.has(candidate):
				weapon = candidate
				break


func answers() -> Script:
	return ReactionWindow


func _validate(state: CombatState) -> StringName:
	if weapon == null or not state.opportunity_weapons(actor).has(weapon):
		return NO_WEAPON
	return &""


func _execute(state: CombatState, dice: Dice) -> Array[CombatEvent]:
	var window := state.pending as ReactionWindow
	state.pending = null
	actor.reaction_available = false
	return AttackSequence.begin(state, actor, window.mover, weapon, dice, true, window)
