## Mode démo : le jeu se joue tout seul, de l'écran titre à la fin de
## l'histoire, puis se ferme.
##
##     godot --path . -- --autoplay --seed=42 --speed=2
##
## - `--seed=N` : graine des dés du combat. Même graine, même partie.
## - `--speed=N` : accélère tout le jeu (Engine.time_scale), 1 par défaut.
## - `--campaign=id` : la campagne jouée (CampaignDef.id) ; sans elle, la
##   première du menu.
##
## Rejeu d'un combat enregistré (voir CombatRecord) :
##
##     godot --path . -- --replay=user://replays/last_combat.json
##
## Le combat reprend la graine et la situation de départ du fichier, joue
## les choix du joueur dans l'ordre, dit si le résultat est le même, puis
## le jeu se ferme.
##
## Escarmouche : une rencontre lancée directement, hors de l'histoire, avec
## le groupe voulu (des ids de fiches, séparés par des virgules). Avec
## `--autoplay`, l'IA joue aussi le groupe et le jeu se ferme à la fin.
##
##     godot --path . -- --encounter=goblin_band --party=fighter_lvl1,fighter_lvl1
##
## Le Guerrier est conduit par la même IA que le Gobelin. Le journal du
## combat est recopié dans la console, avec un résumé à la fin. La partie du
## joueur n'est pas touchée : le mode démo sauvegarde dans un autre fichier.
##
## Note Godot : les arguments placés après `--` sur la ligne de commande sont
## réservés au jeu ; OS.get_cmdline_user_args() les renvoie.
extends Node

const AUTOPLAY_SAVE_PATH := "user://autoplay_save.json"
## Pause entre deux gestes du joueur automatique (écran, réplique, action).
const STEP_DELAY := 0.8

var enabled := false
## Combat à rejouer (option `--replay`), ou `null`.
var replay: CombatRecord
var seed_value := 0
## Escarmouche (options `--encounter` et `--party`) : rencontre et groupe,
## vides hors escarmouche.
var encounter_id: StringName = &""
var party_ids: Array[StringName] = []
## Campagne de la partie (option `--campaign`) ; vide : la première du menu.
var campaign_id: StringName = &""
var speed := 1.0
## Vrai une fois la partie lancée : au retour au menu, le mode démo quitte.
var game_started := false


func _ready() -> void:
	var options := parse(OS.get_cmdline_user_args())
	var replay: String = options["replay"]
	if not replay.is_empty():
		_start_replay(replay, options["speed"])
		return
	enabled = options["enabled"]
	encounter_id = options["encounter"]
	party_ids = options["party"]
	if not encounter_id.is_empty():
		SceneRouter.go_to.call_deferred(SceneRouter.COMBAT)
	if not enabled:
		return
	seed_value = options["seed"]
	campaign_id = options["campaign"]
	speed = options["speed"]
	Engine.time_scale = speed
	SaveManager.path = AUTOPLAY_SAVE_PATH
	if FileAccess.file_exists(AUTOPLAY_SAVE_PATH):
		DirAccess.remove_absolute(AUTOPLAY_SAVE_PATH)
	SaveManager.reload()
	report("graine %d, vitesse ×%s" % [seed_value, speed])


## Lit les arguments du mode démo. Sans `--autoplay`, le mode est éteint.
static func parse(args: PackedStringArray) -> Dictionary:
	var party: Array[StringName] = []
	var options := {
		"enabled": false, "seed": 0, "speed": 1.0, "replay": "", "encounter": &"", "party": party, "campaign": &""
	}
	for arg in args:
		if arg == "--autoplay":
			options["enabled"] = true
		elif arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			options["seed"] = arg.trim_prefix("--seed=").to_int()
		elif arg.begins_with("--encounter="):
			options["encounter"] = StringName(arg.trim_prefix("--encounter="))
		elif arg.begins_with("--campaign="):
			options["campaign"] = StringName(arg.trim_prefix("--campaign="))
		elif arg.begins_with("--party="):
			for id in arg.trim_prefix("--party=").split(",", false):
				party.append(StringName(id))
		elif arg.begins_with("--replay="):
			options["replay"] = arg.trim_prefix("--replay=")
		elif arg.begins_with("--speed=") and arg.trim_prefix("--speed=").is_valid_float():
			options["speed"] = clampf(arg.trim_prefix("--speed=").to_float(), 0.25, 16.0)
	return options


## Charge l'enregistrement et ouvre directement le combat.
func _start_replay(path: String, replay_speed: float) -> void:
	var record := CombatRecord.from_json(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if record == null:
		report("rejeu impossible : « %s » n'est pas un enregistrement de combat lisible." % path)
		SceneRouter.quit_game(1)
		return
	replay = record
	speed = replay_speed
	Engine.time_scale = speed
	SceneRouter.go_to.call_deferred(SceneRouter.COMBAT)


## Le choix du récit que prend la démo, parmi ceux que la bourse permet :
## celui qui mène au passage lu le moins récemment (un passage jamais lu
## d'abord ; pour un test, celui de la réussite), le premier à égalité. La
## démo explore ainsi un lieu sans tourner en rond. `null` si aucun n'est
## permis.
static func story_choice(run: StoryRun) -> ChoiceDef:
	var found: ChoiceDef = null
	var found_seen := 0
	for choice in run.choices():
		if not run.can_afford(choice):
			continue
		var target := choice.success_passage if choice.has_test() else choice.target
		var seen := run.history.rfind(target)
		if found == null or seen < found_seen:
			found = choice
			found_seen = seen
	return found


## Le mode démo traverse-t-il les menus (écran titre, nouvelle partie) ?
## Pas pour une escarmouche, qui ouvre directement son combat.
func drives_menus() -> bool:
	return enabled and encounter_id.is_empty()


## Une ligne dans la console, préfixée pour la repérer.
func report(text: String) -> void:
	print("[démo] %s" % text)


## Attend `seconds` secondes de jeu, puis appelle `then` si `owner_node`
## est toujours là (le joueur a pu changer d'écran entre-temps).
func later(owner_node: Node, then: Callable, seconds: float = STEP_DELAY) -> void:
	await owner_node.get_tree().create_timer(seconds).timeout
	if is_instance_valid(owner_node) and owner_node.is_inside_tree():
		then.call()
