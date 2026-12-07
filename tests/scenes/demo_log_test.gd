# test_parameters est imposé par gdUnit4 (tests paramétrés), sans être lu.
# gdlint: disable=unused-argument
## Les trois parties du mode démo (graines 42, 7 et 1234) se jouent comme
## dans la 1.8.6, ligne à ligne (voir tests/helpers/demo_logs.gd). Garde-fou
## de la 1.9.0 : refaire l'écran ne doit rien changer au jeu.
extends GdUnitTestSuite

const DemoLogs := preload("res://tests/helpers/demo_logs.gd")


func test_demo_games_are_unchanged(seed_value: int, test_parameters := [[42], [7], [1234]]) -> void:
	var path := DemoLogs.path_of(seed_value)
	var expected := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	var difference := _first_difference(expected, DemoLogs.log_of(seed_value))
	var message := "Partie de démo, graine %d : %s" % [seed_value, difference]
	assert_str(difference).override_failure_message(message).is_empty()


## Première ligne qui diffère, avec la précédente pour situer le moment ;
## vide si les journaux sont identiques.
static func _first_difference(expected: PackedStringArray, actual: PackedStringArray) -> String:
	for i in maxi(expected.size(), actual.size()):
		var want := expected[i] if i < expected.size() else "(fin du journal)"
		var got := actual[i] if i < actual.size() else "(fin du journal)"
		if want != got:
			var before := expected[i - 1] if i > 0 and i <= expected.size() else ""
			return "ligne %d, après « %s » : « %s » attendu, « %s » obtenu" % [i + 1, before, want, got]
	return ""
