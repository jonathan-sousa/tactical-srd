## Filtre 1-bit posé sur tout l'écran : l'image passe en deux couleurs, le
## fond et l'encre de la palette choisie (option Palette, Palette.SCREENS),
## et les gris deviennent une trame. Le même filtre donne leur grain aux
## sprites, aux illustrations et à l'interface. Avec la palette Couleur (par
## défaut), le filtre s'efface et les dessins passent en couleur (Art).
##
## Autoload (project.godot) rangé dans `ui/` et non dans `autoload/` : il
## appartient à la présentation, et les services globaux n'en citent rien. Il
## reste en place d'une scène à l'autre et prépare aussi les polices pixel
## (Fonts.prepare) au lancement.
##
## Note Godot : ce CanvasLayer (layer 99) passe au-dessus des scènes, de
## leurs CanvasLayer (le Hud du combat) et du voile des fondus de
## SceneRouter (layer 98), qu'il trame lui aussi. Son ColorRect ne dessine
## pas sa couleur : son shader lit l'écran déjà dessiné en dessous de lui
## (`hint_screen_texture`) et le remplace.
##
## Les fenêtres (infobulles natives, listes déroulantes, boîtes de dialogue)
## sont dessinées après lui et lui échappent : elles prennent directement
## les couleurs de la palette, par le thème (`window_theme`), et le même
## dessin sans lissage que l'écran (`_on_node_added`).
extends CanvasLayer

const SHADER: Shader = preload("res://ui/screen_filter.gdshader")
## Types du thème du projet qui ne servent qu'aux fenêtres : les infobulles
## natives et les listes déroulantes, ouvertes par n'importe quel contrôle.
## Ils sont recolorés dans le thème du projet lui-même ; les bulles dessinées
## dans l'écran ont leur propre type (Bubble), qui passe par le filtre.
const WINDOW_TYPES: Array[StringName] = [&"TooltipPanel", &"TooltipLabel", &"PopupMenu"]
## Types de libellés mis en avant (titres, nom de celui qui parle, du
## personnage, bourse) : en or avec la palette Couleur, à l'encre sinon.
const ACCENT_TYPES: Array[StringName] = [&"TitleLabel", &"HeadingLabel", &"AccentLabel"]
## Seuils de luminance du shader : en dessous, le fond ; au-dessus, l'encre.
const BLACK_POINT := 0.12
const WHITE_POINT := 0.6
## Taille des puces des listes déroulantes et de la croix des boîtes de
## dialogue, comme celles du thème par défaut.
const MARK_SIZE := 16

## Le thème du projet, entièrement recoloré dans la palette en cours, pour
## une fenêtre qui contient des contrôles ordinaires (la confirmation de
## l'écran titre) : `fenetre.theme = ScreenFilter.window_theme`. Il est
## recoloré sur place à chaque changement de palette.
var window_theme := Theme.new()

var _material := ShaderMaterial.new()
## Le rectangle qui porte le filtre, caché avec la palette Couleur.
var _rect := ColorRect.new()
## Fond et encre de la palette en cours.
var _colors := PackedColorArray()
## Le thème du projet tel que chargé, en clair sur sombre : la source de
## chaque recoloration.
var _source: Theme


func _ready() -> void:
	layer = 99
	Fonts.prepare()
	_material.shader = SHADER
	_material.set_shader_parameter(&"black_point", BLACK_POINT)
	_material.set_shader_parameter(&"white_point", WHITE_POINT)
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_source = ThemeDB.get_project_theme().duplicate(true)
	apply_palette(Settings.palette)
	Settings.palette_changed.connect(apply_palette)
	get_tree().node_added.connect(_on_node_added)


## Prend la palette `id` (la première si `id` est inconnu) : le filtre et
## les fenêtres passent à ses deux couleurs. Couleur : pas de filtre, les
## fenêtres gardent les couleurs du thème et les dessins passent en couleur.
func apply_palette(id: String) -> void:
	var colors := Palette.screen(id)
	var color := Palette.is_color(id)
	_colors = colors
	_rect.visible = not color
	Art.set_color(color)
	_material.set_shader_parameter(&"dark_color", colors[0])
	_material.set_shader_parameter(&"light_color", colors[1])
	window_theme.clear()
	window_theme.merge_with(_source)
	# Couleur : les fenêtres gardent le thème, cadres en or brun.
	if color:
		for type in window_theme.get_type_list():
			for name in window_theme.get_stylebox_list(type):
				window_theme.set_stylebox(name, type, framed(window_theme.get_stylebox(name, type)))
	else:
		for type in window_theme.get_type_list():
			for name in window_theme.get_color_list(type):
				window_theme.set_color(name, type, recolor(window_theme.get_color(name, type), colors))
			for name in window_theme.get_stylebox_list(type):
				var style := window_theme.get_stylebox(name, type).duplicate() as StyleBox
				var flat := style as StyleBoxFlat
				if flat != null:
					flat.bg_color = recolor(flat.bg_color, colors)
					flat.border_color = recolor(flat.border_color, colors)
				window_theme.set_stylebox(name, type, style)
	var mark := choice_mark(colors)
	var blank := ImageTexture.create_from_image(Image.create_empty(MARK_SIZE, MARK_SIZE, false, Image.FORMAT_RGBA8))
	for name: StringName in [&"radio_checked", &"checked"]:
		window_theme.set_icon(name, &"PopupMenu", mark)
	for name: StringName in [&"radio_unchecked", &"unchecked"]:
		window_theme.set_icon(name, &"PopupMenu", blank)
	var cross := close_mark(colors)
	for name: StringName in [&"close", &"close_pressed"]:
		window_theme.set_icon(name, &"Window", cross)
	var project := ThemeDB.get_project_theme()
	# Les autres types : le thème d'origine, ses cadres en or brun en Couleur
	# (sur deux tons, le filtre les ramène à l'encre de toute façon).
	for type in _source.get_type_list():
		if type in WINDOW_TYPES:
			continue
		for name in _source.get_stylebox_list(type):
			var style := _source.get_stylebox(name, type)
			project.set_stylebox(name, type, framed(style) if color else style)
	for type in ACCENT_TYPES:
		project.set_color(&"font_color", type, Palette.GOLD if color else _source.get_color(&"font_color", type))
	for type in WINDOW_TYPES:
		for name in window_theme.get_color_list(type):
			project.set_color(name, type, window_theme.get_color(name, type))
		for name in window_theme.get_stylebox_list(type):
			project.set_stylebox(name, type, window_theme.get_stylebox(name, type))
		for name in window_theme.get_icon_list(type):
			project.set_icon(name, type, window_theme.get_icon(name, type))


## Puce de l'élément choisi dans une liste déroulante : un disque d'encre
## cerné de fond, lisible sur le fond comme sur l'élément survolé (encre).
## Les puces du thème par défaut sont grises, hors de la palette.
static func choice_mark(colors: PackedColorArray) -> ImageTexture:
	var image := Image.create_empty(MARK_SIZE, MARK_SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2(MARK_SIZE, MARK_SIZE) / 2.0
	for y in MARK_SIZE:
		for x in MARK_SIZE:
			var distance := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if distance <= 4.0:
				image.set_pixel(x, y, colors[1])
			elif distance <= 5.5:
				image.set_pixel(x, y, colors[0])
	return ImageTexture.create_from_image(image)


## Croix de fermeture des boîtes de dialogue, à l'encre : celle du thème par
## défaut est grise.
static func close_mark(colors: PackedColorArray) -> ImageTexture:
	var image := Image.create_empty(MARK_SIZE, MARK_SIZE, false, Image.FORMAT_RGBA8)
	for i in range(3, MARK_SIZE - 3):
		for offset in 2:
			image.set_pixel(i, mini(i + offset, MARK_SIZE - 4), colors[1])
			image.set_pixel(i, maxi(MARK_SIZE - 1 - i - offset, 3), colors[1])
	return ImageTexture.create_from_image(image)


## Fond et encre que le filtre donne en ce moment.
func colors() -> PackedColorArray:
	return _colors


## Le filtre trame-t-il l'écran ? Faux avec la palette Couleur.
func is_filtering() -> bool:
	return _rect.visible


## Note Godot : chaque fenêtre (Window) est un Viewport, qui dessine dans sa
## propre image avec des textures lissées par défaut ; le réglage du projet
## (sans lissage) ne vaut que pour la fenêtre principale. Sans le filtre pour
## ramener chaque pixel à l'un des deux tons, le texte d'une liste déroulante
## ou d'une boîte de dialogue était flou. Chaque fenêtre ouverte (infobulle
## comprise, créée à la volée) dessine donc ses textures pixel par pixel.
func _on_node_added(node: Node) -> void:
	var window := node as Window
	if window != null:
		window.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST


## Couleur que le filtre donnerait à `color`, sans la trame : le fond sous
## BLACK_POINT, l'encre au-dessus de WHITE_POINT, un mélange entre les deux.
## `colors` : le fond, puis l'encre (Palette.screen).
## Le cadre `style` avec la palette Couleur : son encre (traits, fonds pleins
## du survol) passe à l'or brun de Palette.FRAME ; le fond sombre reste.
static func framed(style: StyleBox) -> StyleBox:
	var flat := style as StyleBoxFlat
	if flat == null:
		return style
	var copy := flat.duplicate() as StyleBoxFlat
	if copy.border_color.is_equal_approx(Palette.INK):
		copy.border_color = Palette.FRAME
	if copy.bg_color.is_equal_approx(Palette.INK):
		copy.bg_color = Palette.FRAME
	return copy


static func recolor(color: Color, colors: PackedColorArray) -> Color:
	var luminance := color.r * 0.299 + color.g * 0.587 + color.b * 0.114
	var level := clampf((luminance - BLACK_POINT) / (WHITE_POINT - BLACK_POINT), 0.0, 1.0)
	var mixed := colors[0].lerp(colors[1], level)
	mixed.a = color.a
	return mixed
