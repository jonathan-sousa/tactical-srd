## Garde-fou d'architecture : le moteur de règles ne doit dépendre d'aucun
## Node, ni des services globaux ni de la présentation, pour rester testable
## sans lancer le jeu ni charger de scène.
extends GdUnitTestSuite

const RULES_DIR := "res://rules"
## Dossiers dont `rules/` ne doit citer aucune classe.
const OUTER_DIRS: Array[String] = ["res://autoload/", "res://scenes/", "res://ui/"]


func test_no_rules_script_extends_node() -> void:
	var scripts := _collect_scripts(RULES_DIR)
	assert_array(scripts).is_not_empty()
	for path in scripts:
		var script: Script = load(path)
		var base := script.get_instance_base_type()
		(
			assert_bool(ClassDB.is_parent_class(base, &"Node"))
			. override_failure_message("%s hérite de %s, donc de Node." % [path, base])
			. is_false()
		)


func test_no_rules_script_uses_an_autoload_or_the_presentation() -> void:
	var forbidden := _outer_names()
	# Garde-fou du garde-fou : les noms ont bien été trouvés.
	assert_array(forbidden).contains(["GameState", "Settings", "Texts", "BoardView"])
	# Un nom de classe, ou un chemin chargé par preload ou load.
	var word := RegEx.create_from_string("\\b(%s)\\b|res://(autoload|scenes|ui)/" % "|".join(forbidden))
	for path in _collect_scripts(RULES_DIR):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			# Les commentaires peuvent nommer la présentation, pas le code.
			if line.strip_edges().begins_with("#"):
				continue
			var found := word.search(line)
			if found != null:
				fail("%s cite %s : %s" % [path, found.get_string(), line.strip_edges()])


## Autoloads (singletons de project.godot) et classes nommées des dossiers de
## présentation et des services globaux.
func _outer_names() -> Array[String]:
	var names: Array[String] = []
	for property in ProjectSettings.get_property_list():
		var setting: String = property["name"]
		if setting.begins_with("autoload/"):
			names.append(setting.trim_prefix("autoload/"))
	for global_class in ProjectSettings.get_global_class_list():
		var path: String = global_class["path"]
		for dir in OUTER_DIRS:
			if path.begins_with(dir):
				names.append(str(global_class["class"]))
	return names


func _collect_scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.append_array(_collect_scripts(dir_path.path_join(sub_dir)))
	return found
