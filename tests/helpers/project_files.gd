## Fichiers du projet, sous-dossiers compris : pour les suites qui
## parcourent les scripts ou les ressources (garde-fous d'architecture,
## matrice du SRD, licences des images et des sons…).
##
## Note Godot : pas de `class_name`, comme les autres aides de test ; les
## suites le chargent avec `preload`. DirAccess lit les dossiers de res://,
## y compris dans un jeu exporté.
extends RefCounted


## Chemins des fichiers sous `dir_path` dont le nom finit par l'une des
## `endings` (« .gd », « _test.gd », « .png »…).
static func under(dir_path: String, endings: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir_path):
		for ending in endings:
			if file.ends_with(ending):
				found.append(dir_path.path_join(file))
				break
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.append_array(under(dir_path.path_join(sub_dir), endings))
	return found


## Scripts GDScript sous `dir_path`.
static func scripts_under(dir_path: String) -> Array[String]:
	return under(dir_path, [".gd"])
