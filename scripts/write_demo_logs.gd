## Réécrit les journaux de référence du mode démo (tests/fixtures/demo_logs/),
## lus par tests/scenes/demo_log_test.gd.
##
##     godot --headless --path . -s scripts/write_demo_logs.gd
##
## Seulement après un changement voulu des règles, de l'IA ou de l'histoire,
## qui modifie les parties : un changement de présentation ne doit jamais
## avoir à les réécrire.
extends SceneTree

const DemoLogs := preload("res://tests/helpers/demo_logs.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DemoLogs.FOLDER)
	for seed_value in DemoLogs.SEEDS:
		var path := DemoLogs.path_of(seed_value)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("\n".join(DemoLogs.log_of(seed_value)) + "\n")
		file.close()
		print("Écrit : ", path)
	quit()
