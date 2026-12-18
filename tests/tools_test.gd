## Outils du projet. Ceux de scripts/ (banc de scénarios, recherche de
## graines) ne sont lancés que par `-s`, jamais par le jeu ni par les autres
## tests : on vérifie ici qu'ils compilent toujours (typage strict compris).
## Godot, le lint (gdtoolkit) et la couverture (uv) ont la même version
## partout.
extends GdUnitTestSuite

const TOOLS: Array[String] = [
	"res://scripts/scenario_runner.gd",
	"res://scripts/find_seeds.gd",
	"res://scripts/write_dice_traces.gd",
	"res://scripts/write_demo_logs.gd",
	"res://scripts/scenarios/exemple_assommer.gd",
	"res://scripts/scenarios/exemple_recit.gd",
]

## Fichiers qui citent la version de gdtoolkit, et comment la lire.
const GDTOOLKIT_PINS: Dictionary[String, String] = {
	"res://scripts/lint.sh": 'GDTOOLKIT_VERSION="([0-9.]+)"',
	"res://.github/workflows/tests.yml": "gdtoolkit(?:==| )([0-9][0-9.]*[0-9])",
	"res://README.md": "gdtoolkit(?:==| )([0-9][0-9.]*[0-9])",
}

## Fichiers qui citent la version d'uv (couverture), et comment la lire.
const UV_PINS: Dictionary[String, String] = {
	"res://.github/workflows/coverage.yml": "uv==([0-9.]+)",
}

## Fichiers qui citent la version de Godot, et comment la lire.
const GODOT_PINS: Dictionary[String, String] = {
	"res://.github/actions/setup-godot/action.yml": "version=([0-9.]+)",
	"res://README.md": "Godot ([0-9]+\\.[0-9]+\\.[0-9]+)",
	"res://AGENTS.md": "Godot ([0-9]+\\.[0-9]+\\.[0-9]+)",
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
	_assert_pinned("gdtoolkit", expected, GDTOOLKIT_PINS)


## uv lance l'outil de couverture : même version pour le poste de travail
## (`mise.toml`) et la CI.
func test_uv_version_is_the_same_everywhere() -> void:
	var expected := _version_in("res://mise.toml", 'uv = "([0-9.]+)"')
	assert_str(expected).override_failure_message("Version d'uv introuvable dans mise.toml").is_not_empty()
	_assert_pinned("uv", expected, UV_PINS)


## Godot : celui qui lance les tests est celui de la CI, du README et des
## consignes.
func test_godot_version_is_the_same_everywhere() -> void:
	var info := Engine.get_version_info()
	var expected := "%d.%d.%d" % [info.major, info.minor, info.patch]
	_assert_pinned("Godot", expected, GODOT_PINS)


## Chaque mention de la version dans chaque fichier, pas seulement la
## première : une ligne oubliée plus bas compte aussi.
func _assert_pinned(tool: String, expected: String, pins: Dictionary[String, String]) -> void:
	for path: String in pins:
		var found := _versions_in(path, pins[path])
		var message := "%s %s attendu dans %s, trouvé %s" % [tool, expected, path, found]
		assert_array(found).override_failure_message(message).is_not_empty()
		for version in found:
			assert_str(version).override_failure_message(message).is_equal(expected)


static func _version_in(path: String, pattern: String) -> String:
	var found := _versions_in(path, pattern)
	return found[0] if not found.is_empty() else ""


static func _versions_in(path: String, pattern: String) -> Array[String]:
	var versions: Array[String] = []
	for found in RegEx.create_from_string(pattern).search_all(FileAccess.get_file_as_string(path)):
		versions.append(found.get_string(1))
	return versions
