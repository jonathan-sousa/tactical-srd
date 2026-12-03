## Les combats joués par l'IA lancent exactement les mêmes dés, dans le même
## ordre, que dans la 1.7.3 (voir tests/helpers/dice_traces.gd). Filet de
## sécurité des remaniements du plan socle 1.8 : le jeu ne doit pas changer.
extends GdUnitTestSuite

const DiceTraces := preload("res://tests/helpers/dice_traces.gd")


func test_combats_roll_the_same_dice() -> void:
	for combat in DiceTraces.COMBATS:
		for seed_value in DiceTraces.SEEDS:
			var path := DiceTraces.path_of(combat, seed_value)
			var expected := FileAccess.get_file_as_string(path).strip_edges().split("\n")
			var difference := _first_difference(expected, DiceTraces.trace_of(combat, seed_value))
			var message := "%s, graine %d : %s" % [combat, seed_value, difference]
			assert_str(difference).override_failure_message(message).is_empty()


## Première ligne qui diffère, avec la précédente pour situer le tour ;
## vide si les traces sont identiques.
static func _first_difference(expected: PackedStringArray, actual: PackedStringArray) -> String:
	for i in maxi(expected.size(), actual.size()):
		var want := expected[i] if i < expected.size() else "(fin de la trace)"
		var got := actual[i] if i < actual.size() else "(fin de la trace)"
		if want != got:
			var before := expected[i - 1] if i > 0 and i <= expected.size() else ""
			return "ligne %d, après « %s » : « %s » attendu, « %s » obtenu" % [i + 1, before, want, got]
	return ""
