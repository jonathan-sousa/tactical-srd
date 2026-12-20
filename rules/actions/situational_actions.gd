## Actions de situation : proposées seulement quand la situation s'y prête
## (un ennemi caché à chercher, une arme à portée de main, être à terre,
## une baguette, une potion, une prise à rompre ou à lâcher). Les autres
## actions sont toujours proposées, grisées avec leur raison si elles sont
## impossibles.
class_name SituationalActions
extends RefCounted


## L'action `id` a-t-elle lieu d'être proposée à `actor` en ce moment ?
static func applies(state: CombatState, actor: Combatant, id: StringName) -> bool:
	match id:
		SearchAction.ID:
			return not Stealth.hidden_enemies_of(state, actor).is_empty()
		InteractAction.PICK_UP_ID:
			return not GroundItems.items_in_reach(state, actor).is_empty()
		StandUpAction.ID:
			return Effects.has_effect(state, actor, Effect.PRONE)
		MagicAction.ID:
			return MagicAction.magic_item_of(actor) != null
		PotionAction.ID:
			return PotionAction.potion_of(actor) != null
		EscapeGrappleAction.ID:
			return Grappling.is_grappled(state, actor)
		ReleaseGrappleAction.ID:
			return not Grappling.grappled_by(state, actor).is_empty()
	return true
