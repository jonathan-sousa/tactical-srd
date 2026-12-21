## Effets en cours sur les combattants (conditions, Esquiver, Préparé,
## Aide…) : les poser, les chercher, les retirer, et les faire expirer au
## bon moment (Effect.Expiry). Règles pures sur l'état du combat.
class_name Effects
extends RefCounted

## Effets tenus par source : un par source et par cible (deux charmeurs,
## deux sources de peur valent chacun pour soi).
const PER_SOURCE: Array[StringName] = [Effect.GRAPPLED, Effect.VEXED, Effect.CHARMED, Effect.FRIGHTENED]


## Applique un effet et prévient la présentation. Le Ralentissement réduit
## aussitôt le déplacement restant si la cible joue en ce moment ; une prise
## l'annule (vitesse 0).
static func apply_effect(state: CombatState, effect: Effect) -> Array[CombatEvent]:
	var was_slowed := has_effect(state, effect.target, Effect.SLOWED)
	add_effect(state, effect)
	if effect.id == Effect.SLOWED and not was_slowed and effect.target == state.active():
		Movement.slow_movement(state)
	if effect.id == Effect.GRAPPLED and effect.target == state.active():
		Movement.stop_movement(state)
	return [EffectAppliedEvent.new(effect.target, effect.id)]


static func has_effect(state: CombatState, combatant: Combatant, id: StringName) -> bool:
	for effect in state.effects:
		if effect.target == combatant and effect.id == id:
			return true
	return false


## Ajoute un effet. Un effet du même nom sur la même cible est remplacé :
## rejouer Esquiver repousse simplement sa fin. Seuls les effets qui valent
## pour leur source se cumulent entre sources différentes : les prises de
## deux agrippeurs, et Vex (l'avantage revient à celui qui a frappé).
static func add_effect(state: CombatState, effect: Effect) -> void:
	if effect.id in PER_SOURCE:
		remove_effect_from(state, effect.target, effect.id, effect.source)
	else:
		remove_effect(state, effect.target, effect.id)
	state.effects.append(effect)
	if effect.id == Effect.ASLEEP:
		effect.target.asleep = true
	elif effect.id == Effect.PARALYZED:
		effect.target.paralyzed = true


## Effet de ce nom sur ce combattant, ou `null`.
static func effect_on(state: CombatState, combatant: Combatant, id: StringName) -> Effect:
	for effect in state.effects:
		if effect.target == combatant and effect.id == id:
			return effect
	return null


## Ce combattant a-t-il cet effet, venu de `source` ?
static func has_effect_from(state: CombatState, combatant: Combatant, id: StringName, source: Combatant) -> bool:
	for effect in state.effects:
		if effect.target == combatant and effect.id == id and effect.source == source:
			return true
	return false


## Retire cet effet s'il vient de `source`. Renvoie vrai s'il était présent.
static func remove_effect_from(state: CombatState, combatant: Combatant, id: StringName, source: Combatant) -> bool:
	for i in state.effects.size():
		if state.effects[i].target == combatant and state.effects[i].id == id and state.effects[i].source == source:
			ended(state.effects[i])
			state.effects.remove_at(i)
			return true
	return false


## Retire un effet. Renvoie vrai s'il était présent.
static func remove_effect(state: CombatState, combatant: Combatant, id: StringName) -> bool:
	for i in state.effects.size():
		if state.effects[i].target == combatant and state.effects[i].id == id:
			ended(state.effects[i])
			state.effects.remove_at(i)
			return true
	return false


## Effets en cours sur ce combattant, dans l'ordre où ils ont commencé.
static func effects_on(state: CombatState, combatant: Combatant) -> Array[StringName]:
	var ids: Array[StringName] = []
	for effect in state.effects:
		if effect.target == combatant:
			ids.append(effect.id)
	return ids


## Retire les effets dont `source` fixe la fin à ce moment-là.
static func expire_effects(state: CombatState, source: Combatant, expiry: Effect.Expiry) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var kept: Array[Effect] = []
	for effect in state.effects:
		if effect.source == source and effect.expiry == expiry:
			ended(effect)
			events.append(EffectEndedEvent.new(effect.target, effect.id))
		else:
			kept.append(effect)
	state.effects = kept
	return events


## Retire les effets comptés en rounds dont `source` est le combattant qui
## commence son tour, quand leur round est venu.
static func expire_rounds(state: CombatState, source: Combatant) -> Array[CombatEvent]:
	var events: Array[CombatEvent] = []
	var kept: Array[Effect] = []
	for effect in state.effects:
		if effect.source == source and effect.expiry == Effect.Expiry.ROUND_REACHED and state.round >= effect.value:
			ended(effect)
			events.append(EffectEndedEvent.new(effect.target, effect.id))
		else:
			kept.append(effect)
	state.effects = kept
	return events


## Aide (action Aider) qui vaut pour le prochain test de `skill` de ce
## combattant, ou `null`.
static func assist_for(state: CombatState, combatant: Combatant, skill: StringName) -> Effect:
	for effect in state.effects:
		if effect.id == Effect.ASSISTED and effect.target == combatant and effect.skill == skill:
			return effect
	return null


## Retire les effets sur `combatant` et ceux qu'il a donnés : il est mort ou
## a quitté le combat, ils n'ont plus d'objet.
static func remove_all_of(state: CombatState, combatant: Combatant) -> void:
	for effect: Effect in state.effects.duplicate():
		if effect.target == combatant or effect.source == combatant:
			ended(effect)
			state.effects.erase(effect)


## Retire `effect`, déjà trouvé (la Concentration retire ceux de son sort).
static func remove(state: CombatState, effect: Effect) -> void:
	ended(effect)
	state.effects.erase(effect)


## Ce qui suit la fin d'un effet, par où qu'il finisse : l'effet endormi
## (Sommeil) tient à jour Combatant.asleep, que `is_down` lit sans l'état
## du combat ; l'effet paralysé, Combatant.paralyzed.
static func ended(effect: Effect) -> void:
	if effect.id == Effect.ASLEEP:
		effect.target.asleep = false
	elif effect.id == Effect.PARALYZED:
		effect.target.paralyzed = false
