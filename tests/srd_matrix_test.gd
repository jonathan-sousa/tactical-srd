## La matrice « règle du SRD → tests » (docs/srd-tests.md) ne cite que des
## tests qui existent : un test renommé ou supprimé la ferait mentir.
##
## Dans la colonne Tests, chaque groupe (séparé par « ; ») commence par un
## fichier de test, `nom_test` ou un chemin, suivi ou non de « › » et de noms
## de tests sans leur préfixe `test_`.
extends GdUnitTestSuite

const MATRIX_PATH := "res://docs/srd-tests.md"
const TESTS_DIR := "res://tests"


func test_every_test_cited_by_the_srd_matrix_exists() -> void:
	var files := _test_files(TESTS_DIR)
	var token := RegEx.create_from_string("`([^`]+)`")
	var cited := 0
	for line in FileAccess.get_file_as_string(MATRIX_PATH).split("\n"):
		var columns := line.split("|")
		# Une ligne de tableau : « | Règle | Tests | », hors en-tête.
		if columns.size() < 4 or columns[2].strip_edges() in ["Tests", "---"]:
			continue
		for group in columns[columns.size() - 2].split(";"):
			# Sans « › », le groupe ne cite que des fichiers (« `a_test`, `b_test` »).
			var parts := group.split("›")
			var file_path := ""
			for found in token.search_all(parts[0]):
				file_path = _resolve(found.get_string(1), files)
				cited += 1
				(
					assert_str(file_path)
					. override_failure_message("La matrice cite un fichier de test absent : %s" % found.get_string(1))
					. is_not_empty()
				)
			if parts.size() < 2 or file_path.is_empty():
				continue
			var source := FileAccess.get_file_as_string(file_path)
			for found in token.search_all(parts[1]):
				var test_name := found.get_string(1)
				cited += 1
				# Une vraie déclaration, en début de ligne : pas un test commenté.
				var declared := RegEx.create_from_string("(?m)^func test_%s\\(" % test_name)
				(
					assert_object(declared.search(source))
					. override_failure_message("%s › %s : test absent" % [file_path, test_name])
					. is_not_null()
				)
	# La matrice a bien été lue (plus d'une centaine de fichiers et de tests
	# cités).
	assert_int(cited).is_greater(100)


## Chemin du fichier cité : un chemin depuis la racine (`tests/…/x_test.gd`)
## tel quel, un nom seul parmi les fichiers de test. Vide s'il n'existe pas.
func _resolve(cited: String, files: Dictionary[String, String]) -> String:
	if cited.contains("/"):
		var path := "res://" + cited
		return path if FileAccess.file_exists(path) else ""
	return files.get(cited, "")


## Fichiers de test, par nom (sans « .gd ») : leurs chemins. Deux fichiers de
## même nom rendraient la matrice ambiguë : c'est un échec.
func _test_files(dir_path: String) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with("_test.gd"):
			found[file.trim_suffix(".gd")] = dir_path.path_join(file)
	for sub_dir in DirAccess.get_directories_at(dir_path):
		var deeper := _test_files(dir_path.path_join(sub_dir))
		for name: String in deeper:
			if found.has(name):
				fail("Deux fichiers de test s'appellent %s : %s et %s" % [name, found[name], deeper[name]])
			found[name] = deeper[name]
	return found
