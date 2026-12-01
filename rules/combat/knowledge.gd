## Ce que le groupe sait des monstres (action Étudier) et les tentatives
## d'influence déjà faites (action Influencer). Règles pures sur l'état du
## combat.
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


## Cette façon d'influencer `target` a-t-elle déjà échoué ?
static func influence_tried(state: CombatState, target: Combatant, skill: StringName) -> bool:
	return state.influence_attempts.has(target) and (state.influence_attempts[target] as Array).has(skill)


static func note_influence(state: CombatState, target: Combatant, skill: StringName) -> void:
	if not state.influence_attempts.has(target):
		state.influence_attempts[target] = []
	(state.influence_attempts[target] as Array).append(skill)
