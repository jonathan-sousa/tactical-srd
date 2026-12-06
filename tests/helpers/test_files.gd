## Chemins des fichiers que les tests écrivent dans user://.
##
## Toutes les copies du projet sur une machine partagent le même dossier
## user:// (il dépend du nom du projet). Le numéro du processus dans le nom
## empêche deux suites lancées en même temps de s'effacer leurs fichiers.
##
## Note Godot : pas de `class_name`, comme les autres aides de test ; les
## suites le chargent avec `preload`.
extends RefCounted


## `user://test-<processus>-<name>`.
static func user_path(name: String) -> String:
	return "user://test-%d-%s" % [OS.get_process_id(), name]
