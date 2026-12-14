## Polices pixel du jeu : Press Start 2P pour les titres, Silkscreen pour le
## texte court (boutons, noms, gras), Pixel Operator pour les textes longs,
## en vraies minuscules (bulles, fiches, journal, récit). Licences dans
## assets/fonts/.
##
## Le thème (ui/theme.tres) fait la répartition : tout texte enrichi
## (RichTextLabel) est en Pixel Operator, son gras et le reste en Silkscreen.
class_name Fonts
extends RefCounted

const TITLE: FontFile = preload("res://assets/fonts/PressStart2P.ttf")
const TEXT: FontFile = preload("res://assets/fonts/Silkscreen.ttf")
const BODY: FontFile = preload("res://assets/fonts/PixelOperator.ttf")
## Taille de dessin des polices des titres et du texte court : leurs pixels
## tombent sur ceux de l'écran à 8 et à ses multiples.
const PIXEL_SIZE := 8
## Taille de dessin de la police des textes longs : dessinée pour 16 px.
const BODY_PIXEL_SIZE := 16


## Rend les polices nettes à toute taille demandée : chacune est dessinée à
## sa taille fixe, puis agrandie du nombre entier de fois le plus proche
## (Silkscreen : 13 → 16, 20 → 24 ; Pixel Operator : tout ce qui est sous 24
## reste à 16). L'import des polices ne règle pas la taille fixe : on la
## pose une fois au lancement, sur les ressources partagées par tout le jeu.
## Le texte dessiné en code (plateau, pions) prend la police du texte.
static func prepare() -> void:
	for font: FontFile in [TITLE, TEXT, BODY]:
		font.fixed_size = BODY_PIXEL_SIZE if font == BODY else PIXEL_SIZE
		font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	ThemeDB.fallback_font = TEXT
