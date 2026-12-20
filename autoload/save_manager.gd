## Lecture et écriture de la sauvegarde (un seul emplacement, en JSON).
##
## - Écriture automatique à chaque nouveau passage du récit (signal
##   `GameState.progress_changed`). Pas de sauvegarde en plein combat ni au
##   milieu d'un test de compétence.
## - Écriture atomique : on écrit un fichier .tmp puis on le renomme. Un
##   plantage pendant l'écriture laisse la sauvegarde précédente intacte.
##   L'enregistrement de combat s'écrit de la même façon (`write_text`).
## - Champ `version` obligatoire, une fonction de migration par version.
## - Sécurité : on ne lit que du JSON, validé champ par champ. Jamais de
##   Resource (.tres, .res) depuis user:// : ces formats peuvent exécuter du
##   code embarqué.
##
## Note Godot : `user://` est le dossier de données du jeu propre à chaque
## joueur (sous Windows : %APPDATA%\Godot\app_userdata\Projet Phénix).
extends Node

enum Status { NONE, OK, CORRUPT, UNKNOWN_VERSION }

## Script de l'autoload GameState, pour typer la partie sauvegardée.
const GameStateScript := preload("res://autoload/game_state.gd")
const CURRENT_VERSION := 8
const DEFAULT_PATH := "user://save_1.json"

## En v1, seul le Guerrier niveau 1 existait, avec 2 utilisations de Second
## Wind et l'Inspiration héroïque : une sauvegarde v1 les reçoit intactes.
const V1_SECOND_WIND_USES := 2
## En v4, le Roublard niveau 1 rejoint le groupe, avec ses 10 PV.
const V4_ROGUE_ID := "rogue_lvl1"
const V4_ROGUE_HP := 10
## En v7, les étapes deviennent les passages de la campagne des gobelins :
## l'embuscade se joue à la fin de l'introduction, et une histoire finie
## (étape vide) s'arrête sur le dernier passage.
const V6_RENAMED_STEPS: Dictionary[String, String] = {"goblin_ambush": "intro"}
const V6_LAST_PASSAGE := "victory"
## En v8, la sauvegarde retient sa campagne : avant, il n'y avait que celle
## des gobelins.
const V7_CAMPAIGN := "goblins"

var path := DEFAULT_PATH
var status: Status = Status.NONE
## Contenu validé (et migré) de la sauvegarde quand `status` vaut OK.
var data: Dictionary = {}

## Fonctions de migration, indexées par la version qu'elles mettent à jour :
## _migrations[1] transforme une sauvegarde v1 en v2.
var _migrations: Dictionary[int, Callable] = {
	1: _migrate_v1_to_v2,
	2: _migrate_v2_to_v3,
	3: _migrate_v3_to_v4,
	4: _migrate_v4_to_v5,
	5: _migrate_v5_to_v6,
	6: _migrate_v6_to_v7,
	7: _migrate_v7_to_v8,
}


func _ready() -> void:
	reload()
	watch(GameState)


## S'abonne à la progression d'une partie pour sauvegarder automatiquement.
func watch(game: GameStateScript) -> void:
	game.progress_changed.connect(func() -> void: save_game(game))


func has_save_file() -> bool:
	return FileAccess.file_exists(path)


## Vrai s'il existe une partie sauvegardée à reprendre.
func can_continue() -> bool:
	return status == Status.OK and not is_story_completed()


## La sauvegarde lue est-elle celle d'une histoire terminée ?
func is_story_completed() -> bool:
	return status == Status.OK and data["story_completed"]


# --- Lecture -------------------------------------------------------------------


## Relit le fichier et met à jour `status` et `data`.
func reload() -> Status:
	data = {}
	if not has_save_file():
		status = Status.NONE
		return status

	# JSON.new().parse() renvoie un code d'erreur sans rien écrire dans la
	# console, contrairement à JSON.parse_string() : un fichier illisible est
	# un cas prévu, pas une erreur du jeu.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		status = Status.CORRUPT
		return status
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		status = Status.CORRUPT
		return status

	var raw: Dictionary = parsed
	if not RecordFields.is_whole_number(raw.get("version")):
		status = Status.CORRUPT
		return status
	var version := int(raw["version"])
	if version > CURRENT_VERSION or (version < CURRENT_VERSION and not _migrations.has(version)):
		status = Status.UNKNOWN_VERSION
		return status

	var migrated := _migrate(raw, version)
	var validated := _validate(migrated)
	if validated.is_empty():
		status = Status.CORRUPT
		return status
	data = validated
	status = Status.OK
	return status


## Applique les migrations une par une jusqu'à la version courante.
func _migrate(raw: Dictionary, version: int) -> Dictionary:
	var current := raw
	while version < CURRENT_VERSION:
		current = _migrations[version].call(current)
		version += 1
	return current


## v2 : ressources du Guerrier (Second Wind, Inspiration héroïque).
func _migrate_v1_to_v2(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	var player: Variant = migrated.get("player")
	if typeof(player) == TYPE_DICTIONARY:
		var player_dict: Dictionary = player
		player_dict["second_wind_uses"] = V1_SECOND_WIND_USES
		player_dict["heroic_inspiration"] = true
	migrated["version"] = 2
	return migrated


## v3 : un groupe de personnages. Le Guerrier seul de la v2 devient un
## groupe d'un personnage.
func _migrate_v2_to_v3(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	migrated["party"] = [migrated.get("player")]
	migrated.erase("player")
	migrated["version"] = 3
	return migrated


## v4 : le Roublard rejoint le groupe, frais (sa fiche donne PV, flèches et
## dé de vie), et l'histoire gagne la bande. L'ancienne fin (« victory »,
## juste après l'embuscade) devient le dialogue d'après l'embuscade.
func _migrate_v3_to_v4(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	var party: Variant = migrated.get("party")
	if typeof(party) == TYPE_ARRAY and not (party as Array).is_empty():
		(
			(party as Array)
			. append(
				{
					"def_id": V4_ROGUE_ID,
					"hp_current": V4_ROGUE_HP,
					"second_wind_uses": 0,
					"heroic_inspiration": false,
				}
			)
		)
	if typeof(migrated.get("story_step")) == TYPE_STRING and migrated["story_step"] == "victory":
		migrated["story_step"] = "after_ambush"
	migrated["version"] = 4
	return migrated


## v5 : repos court en attente (`pending_rest`). Une sauvegarde v4 a déjà
## pris son repos au passage d'étape : rien n'attend.
func _migrate_v4_to_v5(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	migrated["pending_rest"] = false
	migrated["version"] = 5
	return migrated


## v6 : les capacités de chaque personnage rangées par id dans `resources`,
## ses objets gardés dans `extra_items` (PartyMember.upgrade_legacy).
func _migrate_v5_to_v6(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	var party: Variant = migrated.get("party")
	if typeof(party) == TYPE_ARRAY:
		var members: Array = []
		for member: Variant in party:
			members.append(PartyMember.upgrade_legacy(member))
		migrated["party"] = members
	migrated["version"] = 6
	return migrated


## v7 : la partie du récit (StoryRun.to_dict) remplace l'étape : le
## passage, les drapeaux (aucun avant), les passages lus (le seul connu :
## celui en cours), le groupe, le repos court en attente, ni repos long ni
## pièces d'or ni aides de jeu. Les dés du récit, non sauvegardés avant, repartent au
## hasard.
func _migrate_v6_to_v7(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	var step: Variant = migrated.get("story_step")
	if typeof(step) == TYPE_STRING:
		var passage: String = V6_RENAMED_STEPS.get(step, step)
		if passage.is_empty():
			passage = V6_LAST_PASSAGE
		migrated["story"] = {
			"passage": passage,
			"flags": [],
			"history": [passage],
			"party": migrated.get("party"),
			"rest_pending": migrated.get("pending_rest", false),
			"long_rest_pending": false,
			"gold": 0,
			"handouts": [],
		}
	for legacy: String in ["story_step", "party", "pending_rest"]:
		migrated.erase(legacy)
	migrated["version"] = 7
	return migrated


## v8 : la campagne de la partie (CampaignDef.id).
func _migrate_v7_to_v8(raw: Dictionary) -> Dictionary:
	var migrated := raw.duplicate(true)
	migrated["campaign"] = V7_CAMPAIGN
	migrated["version"] = 8
	return migrated


## Renvoie une copie propre et typée, ou un dictionnaire vide si un champ
## manque ou n'a pas le bon type. Un personnage sauvegardé est toujours
## debout : on sauvegarde entre deux étapes (voir PartyMember.from_dict).
func _validate(raw: Dictionary) -> Dictionary:
	var completed: Variant = raw.get("story_completed", false)
	if typeof(completed) != TYPE_BOOL:
		return {}
	# Que la campagne existe encore, GameState.restore le vérifie.
	var campaign: Variant = raw.get("campaign")
	if typeof(campaign) != TYPE_STRING or (campaign as String).is_empty():
		return {}
	var story := _validate_story(raw.get("story"))
	if story.is_empty():
		return {}
	var saved_at: Variant = raw.get("saved_at", "")
	# `known_monsters` : absent des fichiers d'avant l'action Étudier.
	var known: Variant = raw.get("known_monsters", [])
	if not _is_name_list(known):
		return {}
	# `story_dice` : l'état des dés du récit (Dice.state), en texte. Absent
	# ou illisible, les dés repartent au hasard : rien d'autre n'en dépend.
	var dice_state: Variant = raw.get("story_dice", "")
	if typeof(dice_state) != TYPE_STRING or not (dice_state as String).is_valid_int():
		dice_state = ""
	return {
		"version": CURRENT_VERSION,
		"saved_at": saved_at if typeof(saved_at) == TYPE_STRING else "",
		"campaign": campaign,
		"story_completed": completed,
		"story": story,
		"known_monsters": (known as Array).duplicate(),
		"story_dice": dice_state,
	}


## La partie du récit (StoryRun.to_dict), propre, ou un dictionnaire vide.
## Que le passage et le groupe soient ceux de la campagne, StoryRun.from_dict
## le vérifie à la reprise.
static func _validate_story(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var story: Dictionary = raw
	if typeof(story.get("passage")) != TYPE_STRING or typeof(story.get("rest_pending")) != TYPE_BOOL:
		return {}
	if not _is_name_list(story.get("flags")) or not _is_name_list(story.get("history")):
		return {}
	if typeof(story.get("long_rest_pending")) != TYPE_BOOL or not RecordFields.is_whole_number(story.get("gold")):
		return {}
	if not _is_name_list(story.get("handouts")):
		return {}
	var members := PartyMember.from_dict_list(story.get("party"))
	if members.is_empty():
		return {}
	return {
		"passage": story["passage"],
		"flags": (story["flags"] as Array).duplicate(),
		"history": (story["history"] as Array).duplicate(),
		"party": PartyMember.to_dict_list(members),
		"rest_pending": story["rest_pending"],
		"long_rest_pending": story["long_rest_pending"],
		"gold": int(story["gold"]),
		"handouts": (story["handouts"] as Array).duplicate(),
	}


static func _is_name_list(raw: Variant) -> bool:
	if typeof(raw) != TYPE_ARRAY:
		return false
	for entry: Variant in raw:
		if typeof(entry) != TYPE_STRING:
			return false
	return true


## Remet la partie sauvegardée dans GameState. Faux si la sauvegarde ne
## correspond plus aux données du jeu (campagne ou passage disparu, groupe
## différent).
func restore_into(game: GameStateScript) -> bool:
	if status != Status.OK:
		return false
	var restored: bool = (
		game
		. restore(
			data["story"],
			data["story_completed"],
			_known_from(data["known_monsters"]),
			data["story_dice"],
			StringName(data["campaign"]),
		)
	)
	if not restored:
		status = Status.CORRUPT
		return false
	return true


# --- Écriture ------------------------------------------------------------------


## Photographie de la partie, prête à écrire.
static func snapshot(game: GameStateScript) -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true) + "Z",
		"campaign": str(game.campaign.id),
		"story_completed": game.story_completed,
		"story": game.run.to_dict(),
		"known_monsters": _known_to(game.known_monsters),
		"story_dice": game.dice_state(),
	}


static func _known_to(known: Array[StringName]) -> Array[String]:
	var ids: Array[String] = []
	for id in known:
		ids.append(str(id))
	return ids


static func _known_from(raw: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: Variant in raw:
		ids.append(StringName(id))
	return ids


func save_game(game: GameStateScript) -> Error:
	var error := write(snapshot(game))
	if error != OK:
		push_error("Sauvegarde impossible (%s)." % error_string(error))
	reload()
	return error


func write(save: Dictionary) -> Error:
	return write_text(path, JSON.stringify(save, "  "))


## Écriture atomique d'un texte : .tmp complet d'abord, puis renommage. Le
## dossier est créé au besoin. Sert à la sauvegarde, à l'enregistrement de
## combat et aux réglages. Un .tmp incomplet (disque plein) est effacé et
## l'ancien fichier reste en place : l'écriture rend alors une erreur.
func write_text(file_path: String, text: String) -> Error:
	var dir_error := DirAccess.make_dir_recursive_absolute(file_path.get_base_dir())
	if dir_error != OK:
		return dir_error
	var tmp_path := file_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var bytes := text.to_utf8_buffer()
	var stored := _store(file, bytes)
	# Note Godot : flush() pousse sur le disque ce que FileAccess garde en
	# mémoire ; la taille relue est alors celle du fichier réel.
	file.flush()
	var complete := stored and file.get_error() == OK and file.get_length() == bytes.size()
	file.close()
	if not complete:
		DirAccess.remove_absolute(tmp_path)
		return ERR_FILE_CANT_WRITE
	# Le renommage remplace l'ancien fichier en une seule opération.
	return DirAccess.rename_absolute(tmp_path, file_path)


## Écrit les octets dans le fichier ouvert ; faux si l'écriture échoue. À
## part pour qu'un test simule un disque plein.
func _store(file: FileAccess, bytes: PackedByteArray) -> bool:
	return file.store_buffer(bytes)
