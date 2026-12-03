## Réécrit les traces de dés de référence (tests/fixtures/dice_traces/), lues
## par tests/rules/dice_trace_test.gd.
##
##     godot --headless --path . -s scripts/write_dice_traces.gd
##
## Seulement après un changement voulu des règles ou de l'IA, qui modifie
## les combats (comme scripts/find_seeds.gd) : un remaniement ne doit jamais
## avoir à les réécrire.
extends SceneTree

const DiceTraces := preload("res://tests/helpers/dice_traces.gd")


func _initialize() -> void:
	for combat in DiceTraces.COMBATS:
		for seed_value in DiceTraces.SEEDS:
			var path := DiceTraces.path_of(combat, seed_value)
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string("\n".join(DiceTraces.trace_of(combat, seed_value)) + "\n")
			file.close()
			print("Écrit : ", path)
	quit()
