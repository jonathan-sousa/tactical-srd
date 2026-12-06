## Garde-fou d'architecture : les couches de docs/architecture.md.
##
## - Le domaine (`rules/` et les fiches de `data/`) ne dépend d'aucun Node, ni
##   des services globaux, ni de la présentation : il reste testable sans
##   lancer le jeu ni charger de scène.
## - Les services globaux (`autoload/`) connaissent le domaine, jamais la
##   présentation : ils rendent des états, l'écran choisit la phrase.
## - Les dés (`rules/dice/`) sont une brique de base : ils ne citent rien
##   hors de leur dossier.
## - Le jeu ne quitte que par SceneRouter.quit_game, qui libère le son.
extends GdUnitTestSuite

const ProjectFiles := preload("res://tests/helpers/project_files.gd")

## Dossiers du domaine.
const DOMAIN_DIRS: Array[String] = ["res://rules", "res://data"]
const AUTOLOAD_DIR := "res://autoload"
## Dossiers dont le domaine ne doit citer aucune classe.
const OUTER_DIRS: Array[String] = ["res://autoload/", "res://scenes/", "res://ui/"]
## Dossiers de la présentation.
const PRESENTATION_DIRS: Array[String] = ["res://scenes/", "res://ui/"]
const DICE_DIR := "res://rules/dice/"
## Code du jeu (hors outils de scripts/ et tests) : il ne quitte qu'à un
## seul endroit.
const GAME_DIRS: Array[String] = ["res://autoload", "res://data", "res://rules", "res://scenes", "res://ui"]
const QUIT_DOOR := "res://autoload/scene_router.gd"


func test_no_domain_script_extends_node() -> void:
	for dir in DOMAIN_DIRS:
		var scripts := ProjectFiles.scripts_under(dir)
		assert_array(scripts).is_not_empty()
		for path in scripts:
			var script: Script = load(path)
			var base := script.get_instance_base_type()
			var message := "%s hérite de %s, donc de Node." % [path, base]
			assert_bool(ClassDB.is_parent_class(base, &"Node")).override_failure_message(message).is_false()


func test_no_domain_script_uses_an_autoload_or_the_presentation() -> void:
	var forbidden := _autoload_names() + _class_names_in(OUTER_DIRS)
	# Garde-fou du garde-fou : les noms ont bien été trouvés.
	assert_array(forbidden).contains(["GameState", "Settings", "Texts", "BoardView"])
	# Un nom de classe, ou un chemin chargé par preload ou load.
	var word := RegEx.create_from_string("\\b(%s)\\b|res://(autoload|scenes|ui)/" % "|".join(forbidden))
	for dir in DOMAIN_DIRS:
		_assert_never_cites(dir, word)


## Les chemins des scènes restent permis : changer d'écran est le rôle de
## SceneRouter.
func test_no_autoload_uses_the_presentation() -> void:
	var forbidden := _class_names_in(PRESENTATION_DIRS)
	assert_array(forbidden).contains(["Texts", "CombatController"])
	_assert_never_cites(AUTOLOAD_DIR, RegEx.create_from_string("\\b(%s)\\b" % "|".join(forbidden)))


## Les dés ne citent aucune autre classe du jeu, ni un autoload, ni un
## chemin du jeu hors de leur dossier (l'outil de couverture, lui, ajoute
## son propre `preload` à chaque script).
func test_dice_cite_nothing_outside_their_folder() -> void:
	var forbidden := _autoload_names()
	for name in _class_names_in(["res://rules/", "res://data/", "res://autoload/", "res://scenes/", "res://ui/"]):
		if not _class_path(name).begins_with(DICE_DIR):
			forbidden.append(name)
	assert_array(forbidden).contains(["CombatState", "Combatant", "D20Test", "CharacterDef"])
	assert_array(forbidden).not_contains(["Dice", "D20Roll", "Abilities"])
	var paths := "res://(autoload|data|scenes|ui|rules/(?!dice/))"
	var word := RegEx.create_from_string("\\b(%s)\\b|%s" % ["|".join(forbidden), paths])
	_assert_never_cites(DICE_DIR, word)


## Un seul `quit` dans le code du jeu : SceneRouter.quit_game.
func test_the_game_quits_through_one_door() -> void:
	var quit := RegEx.create_from_string("\\.quit\\b")
	var doors: Array[String] = []
	for dir in GAME_DIRS:
		for path in ProjectFiles.scripts_under(dir):
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if not line.strip_edges().begins_with("#") and quit.search(line) != null:
					doors.append(path)
	assert_array(doors).contains_exactly([QUIT_DOOR])


func _assert_never_cites(dir: String, word: RegEx) -> void:
	for path in ProjectFiles.scripts_under(dir):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			# Les commentaires peuvent nommer une autre couche, pas le code.
			if line.strip_edges().begins_with("#"):
				continue
			var found := word.search(line)
			if found != null:
				fail("%s cite %s : %s" % [path, found.get_string(), line.strip_edges()])


## Autoloads (singletons de project.godot).
func _autoload_names() -> Array[String]:
	var names: Array[String] = []
	for property in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with("autoload/"):
			names.append(setting.trim_prefix("autoload/"))
	return names


## Classes nommées (`class_name`) des scripts de ces dossiers.
func _class_names_in(dirs: Array[String]) -> Array[String]:
	var names: Array[String] = []
	for global_class in ProjectSettings.get_global_class_list():
		var path: String = global_class["path"]
		for dir in dirs:
			if path.begins_with(dir):
				names.append(str(global_class["class"]))
	return names


## Chemin du script d'une classe nommée.
func _class_path(name: String) -> String:
	for global_class in ProjectSettings.get_global_class_list():
		if str(global_class["class"]) == name:
			return global_class["path"]
	return ""
