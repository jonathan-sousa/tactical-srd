## Ce que le groupe sait des monstres (action Étudier). Règles pures sur
## l'état du combat. Les tentatives d'Influencer sont suivies par
## InfluenceAction.
class_name Knowledge
extends RefCounted


## Le groupe connaît-il ce type de créature ? Les personnages, toujours ;
## un monstre, une fois étudié (action Étudier).
static func knows(state: CombatState, definition: CharacterDef) -> bool:
	return not definition.is_monster or state.known_monsters.has(definition.id)


## Ses PV exacts sont-ils connus ? Ceux du groupe, et ceux d'un monstre
## étudié ; sinon, seulement son état (Indemne, Blessé, En sang).
static func shows_exact_hp(state: CombatState, combatant: Combatant) -> bool:
	return combatant.side == Combatant.Side.PLAYER or knows(state, combatant.definition)
