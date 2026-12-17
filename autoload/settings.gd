## Options du joueur (volumes général, musique et effets, plein écran,
## texte agrandi, palette, vitesse des combats, choix en combat),
## persistées dans `user://settings.cfg` indépendamment de la sauvegarde, et
## appliquées au démarrage du jeu.
##
## Le fichier porte sa version (`[settings] version`) ; un fichier plus
## ancien est lu par migration (voir `_migrate_choices`).
##
## Note Godot : ConfigFile lit et écrit un fichier de type .ini, avec des
## sections et des clés. On vérifie tout de même le type de chaque valeur :
## le fichier peut avoir été modifié à la main.
##
## Sécurité : ConfigFile sait recréer n'importe quelle valeur de Godot à
## partir de son texte, y compris un objet qui porte un script : un fichier
## piégé exécuterait ce script dès sa lecture. Le texte n'est donc confié à
## ConfigFile que si chaque ligne est une section, un commentaire ou une
## valeur simple (nombre, booléen, chaîne) ; sinon tout le fichier est
## ignoré.
extends Node

## Émis quand le joueur change la taille du texte : les écrans ouverts
## s'adaptent aussitôt.
signal large_text_changed(enabled: bool)
## Émis quand le joueur change de palette : l'écran la prend aussitôt.
signal palette_changed(id: String)

## Vitesse des combats : le rythme des tours adverses (la pause entre deux
## actions) et des animations des pions. Rapide est l'allure d'avant la
## 1.7.1 ; Normale, par défaut, est deux fois plus posée. Pas à pas : allure
## normale, et chaque action adverse attend un clic ou Espace.
enum CombatSpeed { SLOW, NORMAL, FAST, STEP }

## Version du fichier écrit. 1 (sans numéro) : jusqu'à la 1.8.6, un réglage
## par choix en combat ; 2 : un seul réglage, « me demander » ou « décider
## pour moi », et la palette de l'écran.
const VERSION := 2
const DEFAULT_PATH := "user://settings.cfg"
const DEFAULT_VOLUME := 1.0
## Taille la plus petite de l'image du jeu : tout écran se met en page au
## moins à cette taille.
const BASE_SIZE := Vector2i(1280, 720)
## Ligne admise dans le fichier : vide, commentaire, section, ou clé = nombre,
## booléen ou chaîne sans guillemet ni barre oblique inverse à l'intérieur.
const PLAIN_LINE := (
	"^(|[;#].*|\\[[A-Za-z0-9_]+\\]|[A-Za-z0-9_]+ *= *"
	+ '(true|false|-?[0-9]+(\\.[0-9]+)?(e[+-]?[0-9]+)?|"[^"\\\\]*"))$'
)

const SPEED_PACES: Dictionary[CombatSpeed, float] = {
	CombatSpeed.SLOW: 3.0,
	CombatSpeed.NORMAL: 2.0,
	CombatSpeed.FAST: 1.0,
	CombatSpeed.STEP: 2.0,
}

## Version 1 : réglage de chaque choix, « demander » valant 0 (les trois
## premiers), et celui de l'Inspiration héroïque, « jamais » valant 2.
const LEGACY_CHOICE_KEYS: Array[String] = ["halfling_luck", "savage_attacker", "opportunity_attack"]
const LEGACY_INSPIRATION_KEY := "heroic_inspiration"
const LEGACY_ASK := 0
const LEGACY_INSPIRATION_NEVER := 2

var path := DEFAULT_PATH
## Volumes de 0.0 (muet) à 1.0 : général, puis musique et effets, qui
## s'ajoutent au général. Un fichier d'avant le sprint 2 n'a que le volume
## général : les deux autres prennent alors leur valeur par défaut.
var master_volume := DEFAULT_VOLUME
var music_volume := DEFAULT_VOLUME
var effects_volume := DEFAULT_VOLUME
var fullscreen := false
## Texte agrandi dans le journal de combat, les aides et les dialogues.
var large_text := false
## Palette de l'écran : son identifiant (Palette.SCREENS, dans la
## présentation). Vide, ou inconnu de la présentation : la palette par
## défaut.
var palette := ""

## Vitesse des combats (CombatSpeed), Normale par défaut.
var combat_speed := CombatSpeed.NORMAL

## Choix pendant les jets (Chance du Halfelin, Savage Attacker, attaque
## d'opportunité, Inspiration héroïque après un échec), en combat comme dans
## le récit : faux, le jeu
## demande ; vrai, il décide pour le joueur (PendingDecision.automatic_answer).
## Valable pour tous les personnages et toute la partie, il ne se change que
## dans les options.
var automatic_choices := false


func _ready() -> void:
	load_settings()
	apply()


func load_settings() -> void:
	master_volume = DEFAULT_VOLUME
	music_volume = DEFAULT_VOLUME
	effects_volume = DEFAULT_VOLUME
	fullscreen = false
	large_text = false
	palette = ""
	combat_speed = CombatSpeed.NORMAL
	automatic_choices = false
	var config := ConfigFile.new()
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	if not is_plain(text) or config.parse(text) != OK:
		return
	master_volume = _read_volume(config, "master_volume")
	music_volume = _read_volume(config, "music_volume")
	effects_volume = _read_volume(config, "effects_volume")
	fullscreen = _read_bool(config, "display", "fullscreen")
	large_text = _read_bool(config, "display", "large_text")
	var palette_id: Variant = config.get_value("display", "palette", "")
	if typeof(palette_id) == TYPE_STRING:
		palette = palette_id
	var speed: Variant = config.get_value("display", "combat_speed", CombatSpeed.NORMAL)
	if typeof(speed) == TYPE_INT and SPEED_PACES.has(speed):
		combat_speed = speed
	# La section « gameplay » (option « PV ennemis exacts », retirée : seule
	# l'action Étudier les révèle) et la clé `display/fill_screen` (option
	# « Remplir l'écran », retirée avant d'être publiée : l'image remplit
	# toujours l'écran, voir `fit_window`) sont ignorées, puis disparaissent
	# à la prochaine écriture.
	var version: Variant = config.get_value("settings", "version", 1)
	if typeof(version) == TYPE_INT and version >= VERSION:
		automatic_choices = _read_bool(config, "choices", "automatic")
	else:
		automatic_choices = _migrate_choices(config)


## Version 1 : un réglage par choix. Le jeu décide pour le joueur seulement
## si aucun ne demandait : les trois choix sur « toujours » ou « jamais »,
## et l'Inspiration sur « jamais ». Une valeur illisible compte comme
## « demander », la valeur par défaut d'alors.
static func _migrate_choices(config: ConfigFile) -> bool:
	for key in LEGACY_CHOICE_KEYS:
		var choice: Variant = config.get_value("choices", key, LEGACY_ASK)
		if typeof(choice) != TYPE_INT or choice == LEGACY_ASK:
			return false
	var offer: Variant = config.get_value("choices", LEGACY_INSPIRATION_KEY, 0)
	return typeof(offer) == TYPE_INT and offer == LEGACY_INSPIRATION_NEVER


## Multiplicateur des durées du combat (pauses et animations) : 1 en
## Rapide, 2 en Normale, 3 en Lente.
func pace() -> float:
	return SPEED_PACES[combat_speed]


func is_step_by_step() -> bool:
	return combat_speed == CombatSpeed.STEP


func set_combat_speed(value: CombatSpeed) -> void:
	combat_speed = value
	save_settings()


func set_palette(id: String) -> void:
	palette = id
	save_settings()
	palette_changed.emit(id)


func set_automatic_choices(enabled: bool) -> void:
	automatic_choices = enabled
	save_settings()


func save_settings() -> Error:
	var config := ConfigFile.new()
	config.set_value("settings", "version", VERSION)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "large_text", large_text)
	config.set_value("display", "palette", palette)
	config.set_value("display", "combat_speed", int(combat_speed))
	config.set_value("choices", "automatic", automatic_choices)
	return SaveManager.write_text(path, config.encode_to_text())


## Vrai si chaque ligne du texte est une ligne simple (PLAIN_LINE) : rien
## qui demande à ConfigFile de créer un objet.
static func is_plain(text: String) -> bool:
	var line_pattern := RegEx.create_from_string(PLAIN_LINE)
	for line in text.split("\n"):
		if line_pattern.search(line.strip_edges()) == null:
			return false
	return true


func set_master_volume(volume: float) -> void:
	master_volume = clampf(volume, 0.0, 1.0)
	apply_volume()
	save_settings()


func set_music_volume(volume: float) -> void:
	music_volume = clampf(volume, 0.0, 1.0)
	apply_volume()
	save_settings()


func set_effects_volume(volume: float) -> void:
	effects_volume = clampf(volume, 0.0, 1.0)
	apply_volume()
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_window_mode()
	save_settings()


func set_large_text(enabled: bool) -> void:
	large_text = enabled
	save_settings()
	large_text_changed.emit(enabled)


## Taille de police selon l'option : `normal`, ou `large` si le texte est
## agrandi.
func font_size(normal: int, large: int) -> int:
	return large if large_text else normal


func apply() -> void:
	apply_volume()
	palette_changed.emit(palette)
	apply_window_mode()
	fit_window()
	if is_inside_tree() and not get_tree().root.size_changed.is_connected(fit_window):
		get_tree().root.size_changed.connect(fit_window)


## L'image du jeu remplit la fenêtre, sans bande, à l'échelle 1 : un pixel
## du jeu par pixel de l'écran (décision du commanditaire, 2026-12-11 : la
## taille de l'interface se réglera plus tard, même si tout est petit sur
## un grand écran). Les écrans s'y mettent en page : en combat, les colonnes
## gardent leur largeur et le plateau prend le reste.
##
## Note Godot : la fenêtre racine dessine le jeu à la taille
## `content_scale_size`, puis l'agrandit d'un nombre entier de fois
## (réglage `stretch/scale_mode` du projet) ; à la taille de la fenêtre,
## cet agrandissement vaut 1. Godot sait étendre cette taille, mais d'après
## les proportions de la fenêtre seulement : il resterait des bandes. On la
## calcule donc ici, à chaque changement de taille.
func fit_window() -> void:
	if not is_inside_tree():
		return
	var window := get_tree().root
	var fitted := content_size_for(window.size)
	if window.content_scale_size != fitted:
		window.content_scale_size = fitted


## Taille de l'image du jeu pour une fenêtre de `window_size` pixels : la
## fenêtre elle-même, jamais moins que BASE_SIZE (une fenêtre plus petite
## coupe l'image plutôt que de casser la mise en page).
static func content_size_for(window_size: Vector2i) -> Vector2i:
	return window_size.max(BASE_SIZE)


## Note Godot : le volume d'un bus audio se règle en décibels ; le bus
## « Master » reçoit tous les sons, dont ceux des bus « Music » et
## « Effects » (default_bus_layout.tres).
func apply_volume() -> void:
	_apply_bus(&"Master", master_volume)
	_apply_bus(&"Music", music_volume)
	_apply_bus(&"Effects", effects_volume)


static func _apply_bus(bus_name: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		push_error("Bus audio introuvable : %s" % bus_name)
		return
	AudioServer.set_bus_volume_db(index, volume_to_db(volume))
	AudioServer.set_bus_mute(index, volume <= 0.0)


static func _read_bool(config: ConfigFile, section: String, key: String) -> bool:
	var value: Variant = config.get_value(section, key, false)
	return value if typeof(value) == TYPE_BOOL else false


static func _read_volume(config: ConfigFile, key: String) -> float:
	var volume: Variant = config.get_value("audio", key, DEFAULT_VOLUME)
	if typeof(volume) in [TYPE_FLOAT, TYPE_INT]:
		return clampf(float(volume), 0.0, 1.0)
	return DEFAULT_VOLUME


func apply_window_mode() -> void:
	# En mode headless (tests), il n'y a pas de fenêtre à régler.
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)


static func volume_to_db(volume: float) -> float:
	return linear_to_db(maxf(volume, 0.0001))
