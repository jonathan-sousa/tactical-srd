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
			var file_name := ""
			for found in token.search_all(parts[0]):
				file_name = found.get_string(1).get_file().trim_suffix(".gd")
				cited += 1
				(
					assert_bool(files.has(file_name))
					. override_failure_message("La matrice cite un fichier de test absent : %s" % file_name)
					. is_true()
				)
			if parts.size() < 2 or not files.has(file_name):
				continue
			var source := FileAccess.get_file_as_string(files[file_name])
			for found in token.search_all(parts[1]):
				var test_name := found.get_string(1)
				cited += 1
				(
					assert_bool(source.contains("func test_%s(" % test_name))
					. override_failure_message("%s › %s : test absent" % [file_name, test_name])
					. is_true()
				)
	# La matrice a bien été lue (plus d'une centaine de fichiers et de tests
	# cités).
	assert_int(cited).is_greater(100)


## Fichiers de test, par nom (sans « .gd ») : leurs chemins.
func _test_files(dir_path: String) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with("_test.gd"):
			found[file.trim_suffix(".gd")] = dir_path.path_join(file)
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.merge(_test_files(dir_path.path_join(sub_dir)))
	return found
