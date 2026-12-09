## Filtre 1-bit posé sur tout l'écran : l'image passe en deux couleurs,
## encre claire sur fond sombre, et les gris deviennent une trame. Le même
## filtre donne leur grain aux sprites, aux illustrations et à l'interface.
##
## Autoload (project.godot) rangé dans `ui/` et non dans `autoload/` : il
## appartient à la présentation, et les services globaux n'en citent rien. Il
## reste en place d'une scène à l'autre et prépare aussi les polices pixel
## (Fonts.prepare) au lancement.
##
## Note Godot : ce CanvasLayer (layer 99) passe au-dessus des scènes et de
## leurs CanvasLayer (le Hud du combat), sous le voile des fondus de
## SceneRouter (layer 100), qui est noir et n'a pas besoin du filtre. Son ColorRect ne dessine pas sa
## couleur : son shader lit l'écran déjà dessiné en dessous de lui
## (`hint_screen_texture`) et le remplace. Les infobulles des boutons sont
## des fenêtres à part, dessinées après lui : le thème les fait déjà en deux
## couleurs.
extends CanvasLayer

const SHADER: Shader = preload("res://ui/screen_filter.gdshader")


func _ready() -> void:
	layer = 99
	Fonts.prepare()
	var filter_material := ShaderMaterial.new()
	filter_material.shader = SHADER
	filter_material.set_shader_parameter(&"dark_color", Palette.PAPER)
	filter_material.set_shader_parameter(&"light_color", Palette.INK)
	var rect := ColorRect.new()
	rect.material = filter_material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
