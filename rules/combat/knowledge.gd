## Ce que le groupe sait des monstres (action Étudier) et les tentatives
## d'influence déjà faites (action Influencer). Règles pures sur l'état du
## combat.
class_name Knowledge
extends RefCounted


## Le groupe connaît-il ce type de créature ? Les personnages, toujours ;
## un monstre, une fois étudié (action Étudier).
static func knows(state: CombatState, definition: CharacterDef) -> bool:
	return not definition.is_monster or state.known_monsters.has(definition.id)


## Cette façon d'influencer `target` a-t-elle déjà échoué ?
static func influence_tried(state: CombatState, target: Combatant, skill: StringName) -> bool:
	return state.influence_attempts.has(target) and (state.influence_attempts[target] as Array).has(skill)


static func note_influence(state: CombatState, target: Combatant, skill: StringName) -> void:
	if not state.influence_attempts.has(target):
		state.influence_attempts[target] = []
	(state.influence_attempts[target] as Array).append(skill)
