## Les outils de scripts/ (banc de scénarios, recherche de graines) ne sont
## lancés que par `-s`, jamais par le jeu ni par les autres tests : on
## vérifie ici qu'ils compilent toujours (typage strict compris).
extends GdUnitTestSuite

const TOOLS: Array[String] = [
	"res://scripts/scenario_runner.gd",
	"res://scripts/find_seeds.gd",
	"res://scripts/scenarios/exemple_assommer.gd",
]


func test_tools_compile() -> void:
	for path in TOOLS:
		var script: GDScript = load(path)
		assert_object(script).override_failure_message("Illisible : %s" % path).is_not_null()
		assert_bool(script.can_instantiate()).override_failure_message("Ne compile pas : %s" % path).is_true()
