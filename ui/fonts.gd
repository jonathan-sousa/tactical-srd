## Polices pixel du jeu : Press Start 2P pour les titres, Silkscreen pour le
## reste (OFL, licences dans assets/fonts/).
class_name Fonts
extends RefCounted

const TITLE: FontFile = preload("res://assets/fonts/PressStart2P.ttf")
const TEXT: FontFile = preload("res://assets/fonts/Silkscreen.ttf")
## Taille de dessin des deux polices : leurs pixels tombent sur ceux de
## l'écran à 8 et à ses multiples.
const PIXEL_SIZE := 8


## Rend les deux polices nettes à toute taille demandée : chacune est dessinée
## à 8, puis agrandie du nombre entier de fois le plus proche (13 → 16,
## 20 → 24). L'import des polices ne règle pas la taille fixe : on la pose
## une fois au lancement, sur les ressources partagées par tout le jeu.
## Le texte dessiné en code (plateau, pions) prend la police du texte.
static func prepare() -> void:
	for font: FontFile in [TITLE, TEXT]:
		font.fixed_size = PIXEL_SIZE
		font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	ThemeDB.fallback_font = TEXT
