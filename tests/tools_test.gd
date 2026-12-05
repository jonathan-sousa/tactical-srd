## Outils du projet. Ceux de scripts/ (banc de scénarios, recherche de
## graines) ne sont lancés que par `-s`, jamais par le jeu ni par les autres
## tests : on vérifie ici qu'ils compilent toujours (typage strict compris).
## Ceux du lint (gdtoolkit) et de la couverture (uv) ont la même version
## partout.
extends GdUnitTestSuite

const TOOLS: Array[String] = [
	"res://scripts/scenario_runner.gd",
	"res://scripts/find_seeds.gd",
	"res://scripts/write_dice_traces.gd",
	"res://scripts/scenarios/exemple_assommer.gd",
]

## Fichiers qui citent la version de gdtoolkit, et comment la lire.
const GDTOOLKIT_PINS: Dictionary[String, String] = {
	"res://scripts/lint.sh": 'GDTOOLKIT_VERSION="([0-9.]+)"',
	"res://.github/workflows/tests.yml": "gdtoolkit==([0-9.]+)",
	"res://README.md": "gdtoolkit==([0-9.]+)",
}

## Fichiers qui citent la version d'uv (couverture), et comment la lire.
const UV_PINS: Dictionary[String, String] = {
	"res://.github/workflows/coverage.yml": "uv==([0-9.]+)",
}


func test_tools_compile() -> void:
	for path in TOOLS:
		var script: GDScript = load(path)
		assert_object(script).override_failure_message("Illisible : %s" % path).is_not_null()
		assert_bool(script.can_instantiate()).override_failure_message("Ne compile pas : %s" % path).is_true()


## gdtoolkit (gdlint, gdformat) est figé à plusieurs endroits : `mise.toml`
## pour le poste de travail, `scripts/lint.sh`, la CI et le README. Une seule
## version partout, sinon le lint local et celui de la CI divergent.
func test_gdtoolkit_version_is_the_same_everywhere() -> void:
	var expected := _version_in("res://mise.toml", '"pipx:gdtoolkit" = "([0-9.]+)"')
	assert_str(expected).override_failure_message("Version de gdtoolkit introuvable dans mise.toml").is_not_empty()
	for path: String in GDTOOLKIT_PINS:
		var message := "gdtoolkit %s attendu dans %s" % [expected, path]
		assert_str(_version_in(path, GDTOOLKIT_PINS[path])).override_failure_message(message).is_equal(expected)


## uv lance l'outil de couverture : même version pour le poste de travail
## (`mise.toml`) et la CI.
func test_uv_version_is_the_same_everywhere() -> void:
	var expected := _version_in("res://mise.toml", 'uv = "([0-9.]+)"')
	assert_str(expected).override_failure_message("Version d'uv introuvable dans mise.toml").is_not_empty()
	for path: String in UV_PINS:
		var message := "uv %s attendu dans %s" % [expected, path]
		assert_str(_version_in(path, UV_PINS[path])).override_failure_message(message).is_equal(expected)


static func _version_in(path: String, pattern: String) -> String:
	var found := RegEx.create_from_string(pattern).search(FileAccess.get_file_as_string(path))
	return found.get_string(1) if found != null else ""
