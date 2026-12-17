## Journaux du mode démo : la partie entière, de l'écran titre à la fin de
## l'histoire, jouée par l'IA avec une graine (voir autoload/autoplay.gd).
##
## Chaque partie se joue dans un second Godot, sans écran, lancé comme un
## joueur lance le mode démo : scènes, récit, combats et menus compris. Le
## mode démo ne lit pas les réglages du joueur et sauvegarde dans son propre
## fichier : la partie ne dépend que de la graine.
##
## Les journaux de référence (tests/fixtures/demo_logs/) ont été réécrits
## par la 1.10.0 (jalon L3 : la fouille et l'approche de la crête, les
## combats inchangés). Ils doivent rester identiques ligne à ligne. Seul un changement voulu des règles, de l'IA ou
## de l'histoire les réécrit, avec scripts/write_demo_logs.gd.
extends RefCounted

const FOLDER := "res://tests/fixtures/demo_logs"
const SEEDS: Array[int] = [42, 7, 1234]
## Vitesse maximale du mode démo (Autoplay.parse la borne à 16) : la partie
## ne dépend pas de la vitesse, seule sa durée en dépend.
const SPEED := 16
## En-tête de Godot, première ligne de toute sortie.
const GODOT_BANNER := "Godot Engine v"


## Chemin du journal de référence d'une graine.
static func path_of(seed_value: int) -> String:
	return FOLDER.path_join("seed-%d.txt" % seed_value)


## Joue la partie avec cette graine et rend sa sortie, une ligne par entrée.
## Sont retirés l'en-tête de Godot, les lignes vides et la première ligne du
## mode démo, qui cite la vitesse. Tout le reste compte, erreurs comprises :
## une erreur du moteur devient une différence avec la référence.
static func log_of(seed_value: int) -> PackedStringArray:
	var args := PackedStringArray(
		[
			"--headless",
			"--path",
			ProjectSettings.globalize_path("res://"),
			"--",
			"--autoplay",
			"--seed=%d" % seed_value,
			"--speed=%d" % SPEED,
		]
	)
	var output: Array = []
	var exit_code := OS.execute(OS.get_executable_path(), args, output, true)
	var lines := PackedStringArray()
	var header_skipped := false
	for line in "".join(output).split("\n"):
		var text := line.strip_edges(false, true)
		if text.is_empty() or text.begins_with(GODOT_BANNER):
			continue
		if not header_skipped and text.begins_with("[démo]"):
			header_skipped = true
			continue
		lines.append(text)
	if exit_code != 0:
		lines.append("(code de sortie %d)" % exit_code)
	return lines
