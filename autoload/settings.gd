## Options du joueur (volumes général, musique et effets, plein écran, texte
## agrandi, vitesse des combats, choix en combat), persistées dans
## `user://settings.cfg` indépendamment de la sauvegarde, et appliquées au
## démarrage du jeu.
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

## Vitesse des combats : le rythme des tours adverses (la pause entre deux
## actions) et des animations des pions. Rapide est l'allure d'avant la
## 1.7.1 ; Normale, par défaut, est deux fois plus posée. Pas à pas : allure
## normale, et chaque action adverse attend un clic ou Espace.
enum CombatSpeed { SLOW, NORMAL, FAST, STEP }

## Choix en combat, réaction par réaction, comme dans Baldur's Gate 3 :
## demander à chaque fois, toujours, ou jamais. Savage Attacker n'a pas de
## « jamais » (il faut garder un des deux jets) : « toujours » y veut dire
## « garder le meilleur ».
enum Choice { ASK, ALWAYS, NEVER }

const DEFAULT_PATH := "user://settings.cfg"
const DEFAULT_VOLUME := 1.0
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

## Clés des choix réglables, dans l'ordre des options.
const HALFLING_LUCK := LuckWindow.CHOICE_KEY
const SAVAGE_ATTACKER := SavageAttackerWindow.CHOICE_KEY
const OPPORTUNITY_ATTACK := ReactionWindow.CHOICE_KEY
const CHOICE_KEYS: Array[String] = [HALFLING_LUCK, SAVAGE_ATTACKER, OPPORTUNITY_ATTACK]
## Clé de l'offre d'Inspiration héroïque, réglée à part (trois valeurs).
const HEROIC_INSPIRATION := "heroic_inspiration"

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

## Vitesse des combats (CombatSpeed), Normale par défaut.
var combat_speed := CombatSpeed.NORMAL

## Choix réglés : clé → Choice. Par défaut, le jeu demande.
var choices: Dictionary[String, Choice] = {}
## Quand proposer l'Inspiration héroïque (CombatState.InspirationOffer) :
## après un échec par défaut.
var inspiration_offer := CombatState.InspirationOffer.ON_FAILURE


func _ready() -> void:
	load_settings()
	apply()


func load_settings() -> void:
	master_volume = DEFAULT_VOLUME
	music_volume = DEFAULT_VOLUME
	effects_volume = DEFAULT_VOLUME
	fullscreen = false
	large_text = false
	combat_speed = CombatSpeed.NORMAL
	_reset_choices()
	var config := ConfigFile.new()
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	if not is_plain(text) or config.parse(text) != OK:
		return
	master_volume = _read_volume(config, "master_volume")
	music_volume = _read_volume(config, "music_volume")
	effects_volume = _read_volume(config, "effects_volume")
	var full: Variant = config.get_value("display", "fullscreen", false)
	if typeof(full) == TYPE_BOOL:
		fullscreen = full
	var large: Variant = config.get_value("display", "large_text", false)
	if typeof(large) == TYPE_BOOL:
		large_text = large
	var speed: Variant = config.get_value("display", "combat_speed", CombatSpeed.NORMAL)
	if typeof(speed) == TYPE_INT and SPEED_PACES.has(speed):
		combat_speed = speed
	# La section « gameplay » (option « PV ennemis exacts », retirée : seule
	# l'action Étudier les révèle) est ignorée, puis disparaît à la prochaine
	# écriture.
	for key in CHOICE_KEYS:
		var choice: Variant = config.get_value("choices", key, Choice.ASK)
		if typeof(choice) == TYPE_INT and choice >= Choice.ASK and choice <= Choice.NEVER:
			choices[key] = choice
	var offer: Variant = config.get_value("choices", HEROIC_INSPIRATION, CombatState.InspirationOffer.ON_FAILURE)
	if (
		typeof(offer) == TYPE_INT
		and offer >= CombatState.InspirationOffer.ON_FAILURE
		and offer <= CombatState.InspirationOffer.NEVER
	):
		inspiration_offer = offer


func _reset_choices() -> void:
	for key in CHOICE_KEYS:
		choices[key] = Choice.ASK
	inspiration_offer = CombatState.InspirationOffer.ON_FAILURE


## Multiplicateur des durées du combat (pauses et animations) : 1 en
## Rapide, 2 en Normale, 3 en Lente.
func pace() -> float:
	return SPEED_PACES[combat_speed]


func is_step_by_step() -> bool:
	return combat_speed == CombatSpeed.STEP


func set_combat_speed(value: CombatSpeed) -> void:
	combat_speed = value
	save_settings()


## Choix réglé pour cette clé (Choice.ASK par défaut).
func choice(key: String) -> Choice:
	return choices.get(key, Choice.ASK)


func set_choice(key: String, value: Choice) -> void:
	choices[key] = value
	save_settings()


func set_inspiration_offer(value: CombatState.InspirationOffer) -> void:
	inspiration_offer = value
	save_settings()


func save_settings() -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "large_text", large_text)
	config.set_value("display", "combat_speed", int(combat_speed))
	for key in CHOICE_KEYS:
		config.set_value("choices", key, int(choice(key)))
	config.set_value("choices", HEROIC_INSPIRATION, int(inspiration_offer))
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
	apply_window_mode()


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
