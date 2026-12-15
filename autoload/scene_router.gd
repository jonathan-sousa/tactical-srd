## Seul point d'entrée pour changer de scène, avec un fondu au noir, et
## seule porte pour quitter le jeu (`quit_game`).
##
## Note Godot : ce Node est un CanvasLayer haut placé (layer 98), donc son
## voile noir passe au-dessus de toutes les scènes ; seul le filtre de
## l'écran (layer 99) passe au-dessus de lui, et le trame dans les deux
## couleurs de la palette. `process_mode = ALWAYS`
## lui permet de fonctionner même quand le jeu est en pause.
extends CanvasLayer

# L'écran titre est la scène principale (project.godot) : on n'y revient pas.
const MENU := "res://scenes/menu/menu.tscn"
const DIALOGUE := "res://scenes/dialogue/dialogue.tscn"
const COMBAT := "res://scenes/combat/combat.tscn"
const DEFEAT := "res://scenes/defeat/defeat.tscn"
const OPTIONS := "res://scenes/options/options.tscn"
const CREDITS := "res://scenes/credits/credits.tscn"

const FADE_DURATION := 0.25
## Attente avant de quitter, le temps que le mélangeur audio lâche les sons.
const QUIT_DELAY := 0.15

## Durée de chaque fondu ; un test la raccourcit.
var fade_duration := FADE_DURATION
## Ouvre une scène à la place du vrai changement, si elle est donnée. Un test
## la donne : le lanceur de gdUnit4 est lui-même la scène en cours, et le
## vrai changement le remplacerait.
var on_open: Callable

var _veil := ColorRect.new()
var _busy := false
## Scène en cours d'ouverture.
var _target := ""
## Dernière demande arrivée pendant un fondu, vers une autre scène. Elle est
## jouée juste après, au lieu d'être perdue.
var _pending := ""


func _ready() -> void:
	layer = 98
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil.color = Color.BLACK
	_veil.modulate.a = 0.0
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	get_tree().auto_accept_quit = false


# Note Godot : avec `auto_accept_quit` désactivé, fermer la fenêtre envoie
# seulement cette notification ; c'est à nous de quitter.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Quitte le jeu proprement, avec ce code de sortie (1 : rejeu ou
## escarmouche impossible à monter). Le son est coupé, puis on laisse au
## mélangeur audio le temps de libérer les sons en cours, sans quoi Godot
## signale une fuite à la sortie. Sert au bouton Quitter, à la croix de la
## fenêtre et au mode démo.
func quit_game(exit_code: int = 0) -> void:
	AudioManager.release_players()
	# Note Godot : un minuteur suit Engine.time_scale, sauf avec le dernier
	# argument (`ignore_time_scale`). Le mélangeur audio, lui, tourne en temps
	# réel : en démo accélérée (×16), la pause ne durait que 9 ms et des sons
	# restaient tenus à la sortie.
	await get_tree().create_timer(QUIT_DELAY, true, false, true).timeout
	get_tree().quit(exit_code)


func is_changing() -> bool:
	return _busy


## Fondu au noir, changement de scène, retour de l'image.
##
## Pendant un changement, une demande vers la même scène est ignorée (double
## clic) ; une demande vers une autre scène est mise en attente et jouée
## ensuite. Seule la dernière demande en attente est gardée.
func go_to(scene_path: String) -> void:
	if _busy:
		_pending = "" if scene_path == _target else scene_path
		return
	_busy = true
	_target = scene_path
	# Pendant le fondu, le voile bloque la souris.
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	await _fade_to(1.0)

	get_tree().paused = false
	await _open(scene_path)

	await _fade_to(0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	_target = ""
	if not _pending.is_empty():
		var next := _pending
		_pending = ""
		go_to(next)


## Remplace la scène en cours, une fois le voile noir.
func _open(scene_path: String) -> void:
	if on_open.is_valid():
		on_open.call(scene_path)
		await get_tree().process_frame
		return
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		push_error("SceneRouter : impossible d'ouvrir %s (%s)." % [scene_path, error_string(error)])
		return
	await get_tree().scene_changed


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_veil, "modulate:a", alpha, fade_duration)
	await tween.finished
