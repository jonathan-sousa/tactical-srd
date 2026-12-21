# gdlint: disable=max-public-methods
# Boîte à outils des scénarios : chaque méthode publique est une commande.
extends SceneTree
## Banc de scénarios : lance la vraie scène de combat avec une carte, des PV
## et des dés choisis, ou l'écran du récit sur un passage de la campagne, la
## pilote comme un joueur (souris, clavier), prend des captures et vérifie
## l'état et le journal.
##
## Sert aux vérifications de fin de jalon : chaque scénario rejoue une
## situation à vérifier « à la main ». Les scénarios sont jetables ; un
## exemple commenté est dans scripts/scenarios/.
##
## Usage : GODOT_BIN=... scripts/scenario.sh chemin/du/scenario.gd [...]
## (le script lit SCENARIO et OUT dans l'environnement).
##
## Un scénario est un script `extends RefCounted` avec :
##   func configure(r: Variant) -> void : make_encounter, set_party, dice,
##       set_automatic_choices (avant le lancement de la scène), ou story
##       pour partir d'un passage du récit ;
##   func run(r: Variant) -> void : la partie pilotée (coroutine : await
##       r.begin(), r.click(case), r.check(...), r.shot("nom")...).
##
## Récit : `r.story(&"after_ambush")` ouvre l'écran du récit sur une partie
## neuve arrivée à ce passage. Le banc suit ensuite les changements d'écran
## (SceneRouter.on_open) : le combat qu'ouvre un passage se joue avec les
## mêmes dés imposés, puis le récit reprend après la victoire ; chaque écran
## ouvert est noté dans `opened`. Commandes du récit : until_choices,
## choose_option, advance, skip_lines, story_choices, line, roll_card,
## handouts_open ; answer, question, key et shot servent aux deux écrans.
## `r` est ce banc ; il est typé Variant parce que ce script n'a pas de
## class_name (il ne doit pas entrer dans le namespace global du jeu). Les
## appels à `r` ne sont donc pas vérifiés : un scénario commence par
## `@warning_ignore_start("unsafe_method_access", "unsafe_property_access")`
## (ces avertissements sont des erreurs dans project.godot).
##
## Note Godot : un script lancé par `-s` remplace la boucle principale
## (SceneTree) ; _initialize est appelé avant la première image, avant même
## le _ready des autoloads.

## Écrans du jeu, ouverts par le banc lui-même (pas de type : sous `-s`,
## nommer leurs classes compilerait les vues avant les autoloads).
const STORY_SCENE := "res://scenes/story/story.tscn"
const COMBAT_SCENE := "res://scenes/combat/combat.tscn"
## Touches des choix du récit, 1 à 9.
const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var scene: Node
## Chemins des écrans ouverts depuis le récit (SceneRouter.go_to), dans
## l'ordre.
var opened: Array[String] = []
var registry: DataRegistry
var encounter: EncounterDef
var party_ids: Array[StringName] = [&"fighter_lvl1"]
var scripted: ScriptedDice
var out := OS.get_environment("OUT")
var failures: Array[String] = []
var checks := 0
var _scenario: RefCounted
## Partie du récit préparée par `story`, `null` pour un combat seul.
var _story_run: StoryRun
## Journaux des combats déjà quittés (récit), pour journal.txt.
var _past_logs: Array[String] = []
## Réglage « Choix pendant les jets » (vrai : décider pour moi), appliqué une fois
## Settings chargé (son _ready passe après _initialize). Le jeu demande par
## défaut.
var _automatic_choices := false
## Vitesse des combats du scénario (Settings.CombatSpeed) : Rapide par
## défaut, pour que les attentes en images restent celles d'avant la 1.7.1.
var _combat_speed := 2


## Dés de scénario : la file donnée d'abord, puis le hasard d'une graine.
class ScriptedDice:
	extends Dice
	var queue: Array[int] = []
	var fallback: Dice
	var log: Array[String] = []

	func _init(seed_value: int) -> void:
		super()
		fallback = Dice.seeded(seed_value)

	func _roll_die(sides: int) -> int:
		var value: int
		if not queue.is_empty():
			value = queue.pop_front()
			if value < 1 or value > sides:
				push_error("Scénario : %d impossible sur un d%d." % [value, sides])
				value = clampi(value, 1, sides)
			log.append("d%d=%d (imposé)" % [sides, value])
		else:
			value = fallback.roll_die(sides)
			log.append("d%d=%d" % [sides, value])
		return value


func _initialize() -> void:
	var path := OS.get_environment("SCENARIO")
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string(path)
	if script.reload() != OK:
		push_error("Scénario illisible : " + path)
		quit(2)
		return
	_scenario = script.new()
	registry = DataRegistry.load_from()
	scripted = ScriptedDice.new(1)
	# Rien d'écrit dans les vraies données du joueur.
	var settings: Node = root.get_node("Settings")
	settings.set("path", out + "/settings.cfg")
	root.get_node("SaveManager").set("path", out + "/save.json")
	root.get_node("GameState").set("run", null)
	Engine.time_scale = 3.0
	# Le scénario est un script libre (voir l'en-tête) : appel sans type.
	@warning_ignore("unsafe_method_access")
	_scenario.configure(self)
	if _story_run == null:
		scene = _instantiate(COMBAT_SCENE)
		scene.set("encounter_override", encounter)
		scene.set("party_ids", party_ids)
		root.add_child(scene)
	_main()


func _main() -> void:
	await frames(1)
	root.get_node("Settings").set("automatic_choices", _automatic_choices)
	root.get_node("Settings").set("combat_speed", _combat_speed)
	if _story_run != null:
		_start_story()
	await frames(4)
	@warning_ignore("unsafe_method_access")
	await _scenario.run(self)
	var text := "\n\n".join(_past_logs + [log_text()])
	# Tout libérer avant de quitter : sinon Godot signale des fuites.
	root.get_node("SceneRouter").set("on_open", Callable())
	scene.queue_free()
	scene = null
	_scenario = null
	_story_run = null
	encounter = null
	registry = null
	await frames(2)
	_finish(text)


func _finish(text: String) -> void:
	var file := FileAccess.open(out + "/journal.txt", FileAccess.WRITE)
	file.store_string(text + "\n\n--- dés ---\n" + "\n".join(scripted.log))
	file.close()
	print("=== %d vérifications, %d échec(s)" % [checks, failures.size()])
	for failure in failures:
		print("ÉCHEC : " + failure)
	scripted = null
	# Comme le jeu : par SceneRouter.quit_game, qui coupe le son et laisse au
	# mélangeur audio le temps de le lâcher (sinon, fuite signalée à la sortie).
	root.get_node("SceneRouter").call("quit_game", 0 if failures.is_empty() else 1)


# --- Mise en place -------------------------------------------------------------


func character(id: StringName) -> CharacterDef:
	return registry.character(id)


## Carte construite dans le scénario. `enemies` : [[id, case], ...].
func make_encounter(
	size: Vector2i,
	starts: Array[Vector2i],
	enemies: Array,
	blocked: Array[Vector2i] = [],
	difficult: Array[Vector2i] = []
) -> EncounterDef:
	var definition := EncounterDef.new()
	definition.id = &"scenario"
	definition.grid_size = size
	definition.player_starts = starts
	definition.blocked_cells = blocked
	definition.difficult_cells = difficult
	for entry: Array in enemies:
		var placement := EnemyPlacement.new()
		placement.character = character(entry[0])
		placement.cell = entry[1]
		definition.enemies.append(placement)
	encounter = definition
	return definition


func set_party(ids: Array) -> void:
	party_ids.assign(ids)


## Prochains dés lancés, dans l'ordre (ensuite : le hasard).
func dice(values: Array) -> void:
	scripted.queue.assign(values)


## Part du récit : une partie neuve de la campagne `campaign_id` (sans
## elle, la première du menu), arrivée au passage
## `passage_id` (ses effets appliqués : objets, pièces, dangers à venir).
## Rend la partie, à régler dans `configure` (PV, bourse, drapeaux) avant
## que l'écran ne s'ouvre.
func story(passage_id: StringName, campaign_id: StringName = &"") -> StoryRun:
	var registry := DataRegistry.default()
	var campaign := registry.campaigns[0] if campaign_id.is_empty() else registry.campaign(campaign_id)
	assert(campaign != null, "Campagne inconnue : %s" % campaign_id)
	var definitions: Array[CharacterDef] = []
	for id in campaign.party:
		definitions.append(DataRegistry.default().character(id))
	_story_run = StoryRun.start(campaign, definitions)
	if passage_id != campaign.first_passage:
		_story_run.enter(passage_id)
	return _story_run


## La partie du récit en cours (GameState.run).
func story_run() -> StoryRun:
	return root.get_node("GameState").get("run")


func _start_story() -> void:
	var game_state := root.get_node("GameState")
	game_state.set("run", _story_run)
	game_state.set("campaign", _story_run.campaign)
	game_state.set("story_completed", false)
	game_state.set("story_dice", scripted)
	var router := root.get_node("SceneRouter")
	router.set("fade_duration", 0.01)
	router.set("on_open", _open)
	_open(STORY_SCENE)


## Ouvre un écran à la place du précédent, comme SceneRouter (qui appelle
## ce banc à sa place) : le combat avec les dés du scénario.
func _open(path: String) -> void:
	opened.append(path)
	if scene != null:
		if scene.scene_file_path == COMBAT_SCENE:
			_past_logs.append(log_text())
		scene.queue_free()
	scene = _instantiate(path)
	root.add_child(scene)
	current_scene = scene


func _instantiate(path: String) -> Node:
	var screen := (load(path) as PackedScene).instantiate()
	if path == COMBAT_SCENE:
		screen.set("dice", scripted)
		screen.set("record_path", out + "/record.json")
	return screen


# --- Accès -------------------------------------------------------------------


## État partagé de la scène (CombatSession), sans son type : sous `-s`, il
## compilerait les vues avant les autoloads.
func session() -> Object:
	return scene.get("session")


func state() -> CombatState:
	return session().get("state")


func player() -> Combatant:
	return session().get("player")


func combatant(display_name: String) -> Combatant:
	for c in state().combatants:
		if c.display_name == display_name:
			return c
	push_error("Scénario : personne nommé " + display_name)
	return null


## Journal du combat à l'écran ; vide hors d'un combat.
func log_text() -> String:
	var combat_log := scene.get_node_or_null("%CombatLog") as RichTextLabel
	return combat_log.get_parsed_text() if combat_log != null else ""


func hint() -> String:
	return (scene.get_node("%HintLabel") as RichTextLabel).get_parsed_text()


## Redessine pions et panneaux après un changement fait à la main dans l'état.
func refresh() -> void:
	scene.get_node("%CombatHud").call("refresh")
	var tokens: Dictionary = session().get("tokens")
	for c: Combatant in tokens:
		# Pas de type TokenView ici : sous `-s`, il compilerait la vue avant
		# les autoloads qu'elle utilise.
		@warning_ignore("unsafe_method_access")
		tokens[c].refresh()


# --- Attente -----------------------------------------------------------------


func frames(count: int = 1) -> void:
	for i in count:
		await process_frame


## Attend que le joueur ait la main (ou une question), au plus `limit` images.
func until_player_turn(limit: int = 1500) -> bool:
	for i in limit:
		await process_frame
		if is_decision_open():
			return true
		if state() != null and (state().over or _is_player_turn()):
			await frames(3)
			return true
	fail("le joueur n'a pas eu la main à temps")
	return false


## Le joueur a-t-il la main ? PlayerOptions.is_player_turn, chargé au moment
## de l'appel et sans son type : sous `-s`, le nommer compilerait les vues
## avant les autoloads.
func _is_player_turn() -> bool:
	return load("res://scenes/combat/player_options.gd").call("is_player_turn", session())


## Début du combat : attend la main ; décline l'échange d'initiative
## (Alert) s'il est proposé.
func begin() -> void:
	await until_player_turn()
	while is_decision_open() and question().contains("initiative"):
		await answer(false)


## Attend la fin de ce qui se joue (animations, tour ennemi), puis la main.
## Dans le récit : ce qui attend le joueur (voir `_is_story_waiting`) ; au
## menu, rien.
func settle() -> void:
	await frames(3)
	if is_story():
		await _until_story_waits()
		return
	# Ailleurs que dans un combat (le menu, après la fin de l'histoire) :
	# rien à attendre.
	if scene == null or scene.scene_file_path != COMBAT_SCENE:
		return
	await until_player_turn()


## Une question est-elle posée (panneau sur le plateau, ou dans le menu de
## commandes, comme Préparer ; dans le récit, le panneau Oui / Non) ?
func is_decision_open() -> bool:
	if is_story():
		return _story_question() != null
	return (scene.get_node("%DecisionPanel") as Control).visible or bool(command_menu().call("is_choosing"))


func question() -> String:
	if is_story():
		var panel := _story_question()
		return (panel.find_children("*", "Label", true, false)[0] as Label).text if panel != null else ""
	return (scene.get_node("%DecisionQuestionLabel") as RichTextLabel).get_parsed_text()


# --- Gestes du joueur --------------------------------------------------------


func cell_position(cell: Vector2i) -> Vector2:
	var board: BoardView = scene.get_node("%Board")
	return board.get_global_transform() * board.cell_center(cell)


func _mouse(at: Vector2) -> void:
	var screen := root.get_final_transform() * at
	Input.warp_mouse(screen)
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	root.push_input(motion)


func _button(at: Vector2, index: MouseButton) -> void:
	var screen := root.get_final_transform() * at
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = index
		event.pressed = pressed
		event.position = screen
		event.global_position = screen
		root.push_input(event)
		await frames(1)


func _board() -> BoardView:
	return scene.get_node("%Board")


## Le plateau lit la souris avec get_local_mouse_position, que le curseur
## déplacé par warp_mouse ne met pas à jour à temps : on place le curseur
## (pour l'image) et on émet le signal du plateau, comme le ferait son
## _unhandled_input. La conversion pixel -> case n'est pas testée ici.
func hover(cell: Vector2i) -> void:
	_mouse(cell_position(cell))
	_board().set("_hovered", cell)
	_board().queue_redraw()
	_board().cell_hovered.emit(cell)
	await frames(8)


func click(cell: Vector2i) -> void:
	await hover(cell)
	_board().cell_clicked.emit(cell)
	await settle()


func right_click(cell: Vector2i) -> void:
	await hover(cell)
	_board().cell_right_clicked.emit(cell)
	await frames(8)


func click_control(control: Control) -> void:
	var at := control.global_position + control.size / 2.0
	_mouse(at)
	await frames(4)
	await _button(at, MOUSE_BUTTON_LEFT)
	await settle()


func key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		root.push_input(event)
		await frames(1)
	await settle()


## Appuie sur une touche sans attendre la main : pendant le tour d'un
## ennemi (réaction, action préparée).
func press(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		root.push_input(event)
		await frames(1)
	await frames(20)


## Clique une case sans attendre la main (case d'un déplacement préparé).
func pick(cell: Vector2i) -> void:
	await hover(cell)
	_board().cell_clicked.emit(cell)
	await frames(20)


func end_turn() -> void:
	await click_control(scene.get_node("%EndTurnButton"))


## Répond à la question ouverte (oui / non).
func answer(yes: bool) -> void:
	if not is_decision_open():
		fail("aucune question ouverte à laquelle répondre")
		return
	await key(KEY_O if yes else KEY_N)


# --- Récit -------------------------------------------------------------------


## L'écran affiché est-il celui du récit ?
func is_story() -> bool:
	return scene != null and scene.scene_file_path == STORY_SCENE


## Un changement d'écran est-il en cours (fondu de SceneRouter) ?
func is_changing() -> bool:
	return bool(root.get_node("SceneRouter").call("is_changing"))


func _story_question() -> Control:
	var panel := scene.get_node_or_null("Question") as Control
	return panel if panel != null and not panel.is_queued_for_deletion() else null


## Le récit attend-il le joueur : une réplique affichée en entier, des
## choix, une question, un document ouvert ?
func _is_story_waiting() -> bool:
	if _story_question() != null or bool(scene.call("is_handouts_open")):
		return true
	if (scene.get_node("%ChoicePanel") as Control).visible:
		return true
	return not bool(scene.call("is_done")) and not bool(scene.call("is_typing"))


## Attend que le récit attende le joueur, ou, après un changement d'écran,
## que le combat lui donne la main ; au plus `limit` images.
func _until_story_waits(limit: int = 1500) -> void:
	for i in limit:
		if not is_changing():
			if not is_story():
				await until_player_turn()
				return
			if _is_story_waiting():
				await frames(2)
				return
		await process_frame
	fail("le récit n'a rien demandé au joueur à temps")


## Passe les répliques (Tab) jusqu'à ce qui attend une décision : des
## choix, une question, un document ouvert ou un autre écran (le combat :
## y appeler ensuite `begin`).
func until_choices(limit: int = 3000) -> void:
	for i in limit:
		if not is_changing():
			if not is_story():
				await until_player_turn()
				return
			var choices_open := (scene.get_node("%ChoicePanel") as Control).visible
			if choices_open or _story_question() != null or bool(scene.call("is_handouts_open")):
				await frames(2)
				return
			if not bool(scene.call("is_done")):
				scene.call("skip")
		await process_frame
	fail("pas de choix proposé à temps")


## Entrée : finit la réplique qui s'écrit, ou passe à la suivante.
func advance() -> void:
	scene.call("advance")
	await settle()


## Tab : saute les répliques du passage.
func skip_lines() -> void:
	await key(KEY_TAB)


## Choisit le choix (ou le personnage qui tente le test) numéro `index`,
## compté à partir de 0, par sa touche.
func choose_option(index: int) -> void:
	if not (scene.get_node("%ChoicePanel") as Control).visible:
		fail("aucun choix proposé")
		return
	await key(CHOICE_KEYS[index])


## Les choix proposés (ou qui tente le test), avec leur numéro.
func story_choices() -> PackedStringArray:
	return scene.call("choice_texts")


## La réplique affichée : « orateur : texte ».
func line() -> String:
	return "%s : %s" % [(scene.get_node("%SpeakerLabel") as Label).text, (scene.get_node("%TextLabel") as Label).text]


## La carte de jet du récit : « titre : tampon », vide si elle est cachée.
func roll_card() -> String:
	var card := scene.get_node("%RollCard") as Control
	return "%s : %s" % [card.call("headline"), card.call("stamp")] if card.visible else ""


## Un document (aide de jeu) est-il ouvert dans le récit ?
func handouts_open() -> bool:
	return bool(scene.call("is_handouts_open"))


# --- Captures et vérifications ----------------------------------------------


func shot(name: String) -> void:
	await frames(4)
	var image := root.get_viewport().get_texture().get_image()
	if DisplayServer.window_get_size() != Vector2i(image.get_size()):
		# Fenêtre plus grande que la base 1280×720 (SCENARIO_RESOLUTION) : la
		# capture prend l'écran, pour montrer l'image agrandie telle qu'elle
		# s'affiche, bandes comprises. Sous xvfb, l'écran est la fenêtre.
		image = DisplayServer.screen_get_image(DisplayServer.window_get_current_screen())
	image.save_png(out + "/" + name + ".png")
	print("capture : " + name)


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("ok : " + label)
	else:
		fail(label)


func check_log(fragment: String) -> void:
	check(log_text().contains(fragment), "journal contient « %s »" % fragment)


func fail(label: String) -> void:
	failures.append(label)
	print("ÉCHEC : " + label)


# --- Raccourcis ----------------------------------------------------------------


## Vitesse des combats : 0 Lente, 1 Normale, 2 Rapide (défaut du banc),
## 3 Pas à pas.
func set_speed(value: int) -> void:
	_combat_speed = value


## Réglage « Choix pendant les jets » : vrai, le jeu décide pour le joueur.
func set_automatic_choices(enabled: bool) -> void:
	_automatic_choices = enabled
	var settings: Node = root.get_node("Settings")
	if settings.is_node_ready():
		settings.set("automatic_choices", enabled)


func enemies() -> Array[Combatant]:
	var found: Array[Combatant] = []
	for c in state().combatants:
		if c.side == Combatant.Side.ENEMY:
			found.append(c)
	return found


func party() -> Array[Combatant]:
	return state().party()


## Joue dans la scène des événements produits à la main (dégâts imposés…).
func play(events: Array[CombatEvent]) -> void:
	await scene.get_node("%EventPlayer").call("play", events)
	refresh()
	await frames(4)


## Répond à une question à choix (1, 2…) par sa touche.
func choose(index: int) -> void:
	if not is_decision_open():
		fail("aucune question à choix ouverte")
		return
	await key([KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9][index])


## Option « Assommer » de la page Attaquer.
func knock_out_button() -> Button:
	return session().get("knock_out_button")


## Menu de commandes (CommandMenu), dans la colonne de gauche. Sans son
## type : sous `-s`, il compilerait ses cases de coût avant les autoloads.
func command_menu() -> Control:
	return scene.get_node("%CommandMenu")


## Ouvre la page Attaquer (armes, mains nues, Assommer) du menu.
func open_attack_menu() -> void:
	command_menu().call("show_main")
	await click_control(command_menu().get("attack_button"))


## Ouvre la page Actions du menu (Foncer, Préparer, Aider, Interagir…).
func open_actions_menu() -> void:
	command_menu().call("show_main")
	await click_control(command_menu().get("actions_button"))


## Bouton de l'arme de cet identifiant, dans la page Attaquer (l'ouvrir
## d'abord avec open_attack_menu pour cliquer dessus).
func weapon_button(weapon_id: StringName) -> Button:
	var buttons: Dictionary = session().get("weapon_buttons")
	for weapon: WeaponDef in buttons:
		if weapon.id == weapon_id:
			return buttons[weapon]
	fail("pas de bouton d'arme « %s »" % weapon_id)
	return null


## Bouton d'une option à mains nues, dans la page Attaquer (mode :
## &"unarmed_strike", &"grapple", &"shove").
func unarmed_button(mode: StringName) -> Button:
	var buttons: Dictionary = session().get("unarmed_buttons")
	if not buttons.has(mode):
		fail("pas de bouton « Mains nues » « %s »" % mode)
	return buttons.get(mode)


## Pendant le tour de l'ennemi actif, lui impose un déplacement (l'IA ne
## choisirait pas forcément de partir), puis laisse le contrôleur poser la
## question de réaction au joueur. L'IA doit attendre : mettre
## `scene.enemy_action_delay` assez long avant son tour.
func enemy_moves(cell: Vector2i) -> void:
	var mover := state().active()
	var events := MoveAction.new(mover, cell).execute(state(), scripted)
	await scene.get_node("%EventPlayer").call("play", events)
	scene.call("answer_pending")
	await frames(10)


## Ligne d'action du menu (id : &"dash", &"interact"…), dans la page
## Actions (open_actions_menu) ; Second souffle est dans Capacités.
func action_button(id: StringName) -> Button:
	var buttons: Dictionary = session().get("action_buttons")
	return buttons.get(id)


## Survole un bouton (sa bulle s'affiche).
func hover_control(control: Control) -> void:
	_mouse(control.global_position + control.size / 2.0)
	await frames(10)


## Bulle du plateau (BoardTooltip).
func tooltip() -> Control:
	return session().get("tooltip")


## Texte de la bulle du plateau, cartouche compris (BoardTooltip.text).
func tooltip_text() -> String:
	return str(tooltip().call("text"))


## Options de la question à choix ouverte.
func choices() -> PackedStringArray:
	var found: PackedStringArray = []
	var row: Node = (scene.get_node("%DecisionYesButton") as Node).get_parent()
	for child in row.get_children():
		if (
			child is Button
			and (child as Button).visible
			and child != scene.get_node("%DecisionYesButton")
			and child != scene.get_node("%DecisionNoButton")
		):
			found.append((child as Button).text)
	return found
