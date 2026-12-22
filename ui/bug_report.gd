## Paquet de bug : ce qu'il faut pour reproduire ce que le joueur voit, dans
## un dossier daté de `user://reports/`. La capture de l'écran, le dernier
## combat enregistré (il se rejoue : `--replay=`), la sauvegarde, et une
## fiche (version, palette, système). F9 le produit (QaBridge), comme la
## commande `report` du pont des testeurs.
class_name BugReport
extends RefCounted

const ROOT := "user://reports/"
const SCREENSHOT := "screenshot.png"
const INFO := "info.json"
const LAST_COMBAT := "user://replays/last_combat.json"


## Écrit le paquet et rend son dossier (chemin `user://`).
static func create(tree: SceneTree) -> String:
	var folder := ROOT + Time.get_datetime_string_from_system().replace(":", "-") + "/"
	DirAccess.make_dir_recursive_absolute(folder)
	var image := tree.root.get_texture().get_image()
	if image != null:
		image.save_png(folder + SCREENSHOT)
	for source: String in [LAST_COMBAT, SaveManager.path]:
		if FileAccess.file_exists(source):
			DirAccess.copy_absolute(source, folder + source.get_file())
	var file := FileAccess.open(folder + INFO, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(info(), "\t"))
	return folder


## La fiche du paquet : ce qui ne se voit pas sur la capture.
static func info() -> Dictionary:
	return {
		"version": ProjectSettings.get_setting("application/config/version"),
		"palette": Settings.palette,
		"combat_speed": Settings.combat_speed,
		"os": OS.get_name(),
		"date": Time.get_datetime_string_from_system(),
		"window": DisplayServer.window_get_size(),
	}
