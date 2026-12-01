## Lâcher prise (SRD « Grappling » : « the grappler can release the target
## at any time (no action required) ») : gratuit, la main redevient libre.
## Dans le jeu, pendant son propre tour.
class_name ReleaseGrappleAction
extends Action

const ID := &"release_grapple"

## Type de l'action dans un enregistrement de combat (CombatRecord).
const RECORD := "release"

var target: Combatant


func _init(p_actor: Combatant, p_target: Combatant) -> void:
	super(p_actor)
	target = p_target


func _validate(state: CombatState) -> StringName:
	if target == null or not Grappling.grappled_by(state, actor).has(target):
		return NOT_GRAPPLING
	return &""


func _execute(state: CombatState, _dice: Dice) -> Array[CombatEvent]:
	return Grappling.end_grapple(state, target, actor, GrappleEndedEvent.RELEASED)


func to_record() -> Dictionary:
	return {"type": RECORD, "cell": RecordFields.cell_to_array(target.position)}


## Relit un choix enregistré par `to_record` ; `null` si l'entrée est
## invalide.
static func from_record(entry: Dictionary, actor: Combatant, state: CombatState) -> Action:
	var held_target := RecordFields.combatant_at(state, entry.get("cell"))
	return ReleaseGrappleAction.new(actor, held_target) if held_target != null else null
