## Les deux jeux de dessins : en couleur (palette Couleur, par défaut), ou
## en 1-bit pour les palettes à deux tons, que le filtre de l'écran trame.
## Chaque image du jeu (`res://assets/…`) peut avoir sa version en couleur,
## à la même place sous `res://assets/color/…`, de même taille et, pour une
## planche, avec chaque tuile au même endroit. Une image sans version en
## couleur sert dans les deux cas.
##
## Les fiches de contenu (`.tres`) citent les dessins 1-bit ; la
## présentation passe chaque image par `texture()` avant de l'afficher, et
## reçoit une image qui change d'elle-même avec la palette.
##
## Note Godot : une AtlasTexture affiche une région d'une autre texture, et
## toute sa texture quand la région est vide. Changer sa texture source
## (`atlas`) la fait redessiner là où elle est posée (bouton, TextureRect) ;
## un nœud qui dessine en code (`_draw`) se redessine lui-même au signal
## `Settings.palette_changed`.
class_name Art
extends RefCounted

## Racine des dessins en couleur, qui reprend l'arborescence de `res://assets/`.
const COLOR_ROOT := "res://assets/color/"
const ROOT := "res://assets/"

## Vrai : les dessins en couleur. Réglé par le filtre de l'écran
## (ScreenFilter), selon la palette.
static var color := true
## Image affichée pour chaque image d'origine : son relais (une AtlasTexture
## dont la source suit la palette).
static var _relays: Dictionary[Texture2D, AtlasTexture] = {}


## L'image `source` telle qu'elle s'affiche avec la palette en cours, et qui
## suivra la palette ; `null` pour `null`. La même image d'origine rend
## toujours le même relais.
static func texture(source: Texture2D) -> Texture2D:
	if source == null:
		return null
	if not _relays.has(source):
		var relay := AtlasTexture.new()
		var region := source as AtlasTexture
		if region != null:
			relay.region = region.region
		_relays[source] = relay
		_point(relay, source)
	return _relays[source]


## La version à afficher d'une image entière (pas d'une région) : en
## couleur si la palette l'est et que cette version existe, sinon l'image.
static func variant(source: Texture2D) -> Texture2D:
	if not color or not source.resource_path.begins_with(ROOT):
		return source
	var path := COLOR_ROOT + source.resource_path.trim_prefix(ROOT)
	if not ResourceLoader.exists(path):
		return source
	return load(path) as Texture2D


## Passe aux dessins en couleur (`enabled`) ou en 1-bit : chaque relais
## change de source.
static func set_color(enabled: bool) -> void:
	color = enabled
	for source: Texture2D in _relays:
		_point(_relays[source], source)


static func _point(relay: AtlasTexture, source: Texture2D) -> void:
	var region := source as AtlasTexture
	relay.atlas = variant(region.atlas if region != null else source)
