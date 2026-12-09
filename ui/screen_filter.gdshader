// Filtre 1-bit de tout l'écran (voir ui/screen_filter.gd).
// Chaque pixel prend l'une des deux couleurs selon sa luminance ; les gris
// deviennent une trame de Bayer 4×4, dont chaque point fait `dot_size` pixels
// de l'image de base (1280×720).
shader_type canvas_item;

// Note Godot : `hint_screen_texture` donne ce qui est déjà dessiné sous ce
// nœud ; `filter_nearest` le lit pixel par pixel, sans lissage.
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform vec4 dark_color : source_color = vec4(0.055, 0.051, 0.078, 1.0);
uniform vec4 light_color : source_color = vec4(0.925, 0.894, 0.816, 1.0);
// Luminances ramenées au noir et au clair francs : en dessous de
// `black_point`, sombre ; au-dessus de `white_point`, clair ; tramé entre les deux.
// Le clair commence bas : les textes en couleur (or, gris discret, rouge)
// restent lisibles d'un seul ton ; seuls les gris moyens se trament.
uniform float black_point = 0.12;
uniform float white_point = 0.6;
uniform float dot_size = 2.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);


float threshold(vec2 fragment) {
	ivec2 cell = ivec2(mod(floor(fragment / dot_size), 4.0));
	return (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
}


void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float luminance = dot(color, vec3(0.299, 0.587, 0.114));
	float level = clamp((luminance - black_point) / (white_point - black_point), 0.0, 1.0);
	COLOR = level > threshold(FRAGCOORD.xy) ? light_color : dark_color;
}
