## Combat à jouer, résolu avant de monter la scène : rencontre, fiches,
## situation de départ du groupe, graine des dés, réglage de l'Inspiration
## héroïque, enregistrement ou non des choix.
##
## Un combat se lance de quatre façons (`Mode`) : rejouer un enregistrement,
## une escarmouche demandée en ligne de commande (Autoplay), l'étape en cours
## de l'histoire, ou la scène seule (F6 dans l'éditeur, ou un test).
## CombatController lit les autoloads et choisit la façon ; CombatSetup fait
## le reste sans scène, et se teste seul.
class_name CombatSetup
extends RefCounted

enum Mode { REPLAY, SKIRMISH, STORY, STANDALONE }

var mode: Mode
## Identifiant de la rencontre demandée (pour signaler une rencontre
## introuvable).
var encounter_id: StringName
## Rencontre trouvée, ou `null`.
var encounter: EncounterDef
## Fiches demandées, dans l'ordre des cases de départ de la rencontre.
var party_ids: Array[StringName] = []
## Les fiches trouvées dans le registre ; une fiche introuvable manque.
var definitions: Array[CharacterDef] = []
## Situation de départ du groupe : vide, celle des fiches (PV et ressources
## pleins). Dans l'histoire, ce que le groupe garde d'un combat à l'autre ;
## en rejeu, celle du fichier.
var members: Array[PartyMember] = []
## Monstres étudiés plus tôt dans l'histoire, qui restent connus.
var known_monsters: Array[StringName] = []
## Enregistrement rejoué (mode REPLAY), sinon `null`.
var replay: CombatRecord
## Graine des dés, fixée par `settle`.
var seed_value := -1
## Quand proposer l'Inspiration héroïque, fixé par `settle`.
var inspiration_offer := CombatState.InspirationOffer.ON_FAILURE
## Vrai si les choix du joueur s'enregistrent (CombatRecord), fixé par
## `settle`.
var recorded := false


## Rejouer un enregistrement : sa rencontre, son groupe tel qu'il était.
static func for_replay(registry: DataRegistry, record: CombatRecord) -> CombatSetup:
	var ids: Array[StringName] = []
	for member in record.party:
		ids.append(member.id)
	var setup := _create(Mode.REPLAY, registry, record.encounter_id, registry.encounter(record.encounter_id), ids)
	setup.members = record.party
	# Les mêmes bornes que pour une sauvegarde (GameState.restore).
	if setup.definitions.size() == setup.members.size():
		for i in setup.members.size():
			setup.members[i].clamp_to(setup.definitions[i])
	setup.replay = record
	return setup


## Escarmouche de la ligne de commande : une rencontre du jeu, des fiches
## fraîches. Sans fiches demandées, celles de `default_ids`.
static func for_skirmish(
	registry: DataRegistry, id: StringName, ids: Array[StringName], default_ids: Array[StringName]
) -> CombatSetup:
	return _create(Mode.SKIRMISH, registry, id, registry.encounter(id), default_ids if ids.is_empty() else ids)


## Étape de l'histoire : sa rencontre, le groupe de l'histoire tel qu'il est
## (`members`) et les monstres qu'il connaît.
static func for_story(
	registry: DataRegistry,
	story_encounter: EncounterDef,
	ids: Array[StringName],
	party: Array[PartyMember],
	known: Array[StringName],
) -> CombatSetup:
	var id: StringName = story_encounter.id if story_encounter != null else &""
	var setup := _create(Mode.STORY, registry, id, story_encounter, ids)
	setup.members = party
	setup.known_monsters = known
	return setup


## Scène seule : la rencontre imposée (`override`, par un test) ou celle de
## l'inspecteur, des fiches fraîches.
static func standalone(
	registry: DataRegistry, id: StringName, override: EncounterDef, ids: Array[StringName]
) -> CombatSetup:
	if override != null:
		return _create(Mode.STANDALONE, registry, override.id, override, ids)
	return _create(Mode.STANDALONE, registry, id, registry.encounter(id), ids)


static func _create(
	p_mode: Mode, registry: DataRegistry, id: StringName, found: EncounterDef, ids: Array[StringName]
) -> CombatSetup:
	var setup := CombatSetup.new()
	setup.mode = p_mode
	setup.encounter_id = id
	setup.encounter = found
	setup.party_ids = ids
	for character_id in ids:
		var definition := registry.character(character_id)
		if definition != null:
			setup.definitions.append(definition)
	return setup


## Le combat peut-il se lancer ? Il faut la rencontre, au moins une fiche,
## toutes les fiches demandées, et une case de départ pour chacune.
func is_valid() -> bool:
	return (
		encounter != null
		and not party_ids.is_empty()
		and definitions.size() == party_ids.size()
		and encounter.player_starts.size() >= party_ids.size()
	)


## Fixe la graine, l'Inspiration et l'enregistrement.
## - `rigged` : les dés sont imposés (un test) ; la graine reste `chosen_seed`.
## - `demo` : mode démo, avec sa graine `demo_seed` ; le réglage de
##   l'Inspiration reste celui par défaut, comme dans le simulateur.
## - `chosen_seed` : graine imposée (un test), -1 pour la tirer au hasard.
## - `player_offer` : le réglage de l'Inspiration choisi par le joueur.
## En rejeu, graine et Inspiration sont celles du fichier. Seul un combat
## joué par le joueur avec des dés à graine s'enregistre.
func settle(
	rigged: bool, demo: bool, demo_seed: int, chosen_seed: int, player_offer: CombatState.InspirationOffer
) -> void:
	recorded = not rigged and not demo and replay == null
	if replay != null and not rigged:
		seed_value = replay.seed_value
	elif demo and not rigged:
		seed_value = demo_seed
	elif chosen_seed >= 0 or rigged:
		seed_value = chosen_seed
	else:
		seed_value = randi()
	if replay != null:
		inspiration_offer = replay.inspiration_offer
	elif not demo:
		inspiration_offer = player_offer
