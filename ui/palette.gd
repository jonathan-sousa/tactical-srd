## Couleurs de l'interface, au même endroit. Le thème (ui/theme.tres)
## reprend les mêmes valeurs pour les contrôles ; ces constantes servent au
## dessin en code (plateau, pions, journal).
class_name Palette
extends RefCounted

## Les deux tons du dessin. Avec une palette à deux tons, tout ce qui est
## dessiné passe par le filtre 1-bit (ScreenFilter), qui ramène chaque pixel
## sombre au fond de la palette choisie (SCREENS) et chaque pixel clair à
## son encre. Le jeu se dessine donc toujours en clair sur sombre, quelle que
## soit la palette ; la palette Couleur l'affiche tel quel.
## Encre claire, pour le texte et les traits.
const INK := Color(0.925, 0.894, 0.816)
## Fond sombre.
const PAPER := Color(0.055, 0.051, 0.078)
## Cadres de l'interface avec la palette Couleur : l'or brun des panneaux de
## bois des premières versions, à la place de l'encre des traits et des fonds
## pleins (survol). Le texte garde l'encre.
const FRAME := Color(0.82, 0.6, 0.34)

## La palette Couleur : pas de filtre, et les dessins en couleur (Art).
const COLOR := &"color"
## Palettes de l'écran (option Palette), dans l'ordre de la liste : le fond,
## puis l'encre. La première, Couleur, est celle par défaut : ses deux tons
## sont ceux du dessin, sans filtre. Les autres ramènent l'écran à deux
## tons ; Papier est l'inverse de Crème, de l'encre sombre sur un fond
## clair. Leurs noms sont dans Texts.PALETTE_NAMES.
const SCREENS: Dictionary[StringName, Array] = {
	COLOR: [PAPER, INK],
	&"cream": [PAPER, INK],
	&"amber": [Color(0.08, 0.04, 0.0), Color(1.0, 0.69, 0.0)],
	&"phosphor": [Color(0.02, 0.07, 0.03), Color(0.2, 1.0, 0.4)],
	&"sepia": [Color(0.17, 0.11, 0.06), Color(0.91, 0.82, 0.64)],
	&"paper": [INK, Color(0.1, 0.09, 0.08)],
}

## Or : titres, tour en cours, combattant actif.
const GOLD := Color(1.0, 0.85, 0.3)
## Texte courant, clair sur fond sombre.
const TEXT := Color(0.95, 0.92, 0.86)
## Texte discret : détails, informations secondaires.
const MUTED := Color(0.65, 0.64, 0.66)
## Danger : chute, mort, dégâts.
const DANGER := Color(1.0, 0.45, 0.4)
## Soin.
const HEAL := Color(0.55, 0.9, 0.55)
## Coûts du tour : action (or), action bonus (vert), réaction (violet),
## déplacement (bleu). Pastilles du budget et liserés des boutons.
const ACTION := Color(1.0, 0.85, 0.3)
const BONUS_ACTION := Color(0.45, 0.85, 0.45)
const REACTION := Color(0.72, 0.56, 1.0)
const MOVEMENT := Color(0.36, 0.6, 0.95)
## Ce qui ne coûte rien (changer d'arme).
const FREE := Color(0.6, 0.58, 0.62)
## Coût déjà dépensé ce tour-ci : un gris moyen, que le filtre 1-bit trame.
const SPENT := Color(0.33, 0.33, 0.33)
## Nom d'un allié dans les bulles.
const ALLY := Color(0.6, 0.75, 1.0)
## Effets en cours (À terre, Sapé…) dans les bulles.
const EFFECT := Color(0.8, 0.7, 1.0)
## Nom d'un élément du décor dans les bulles.
const TERRAIN := Color(0.85, 0.79, 0.64)


## Fond et encre de la palette `id` ; la première si `id` est vide ou
## inconnu (un fichier de réglages modifié à la main, une palette retirée).
static func screen(id: String) -> PackedColorArray:
	var pair: Array = SCREENS.get(StringName(id), SCREENS.values()[0])
	return PackedColorArray(pair)


## Couleur des cadres dessinés en code (bandeau de tour, fiche) : l'or brun
## en couleur (Art.color), l'encre sinon, comme les cadres du thème.
static func frame() -> Color:
	return FRAME if Art.color else INK


## La palette `id` est-elle Couleur (sans filtre) ? Vrai aussi pour `id`
## vide ou inconnu, qui prend la première.
static func is_color(id: String) -> bool:
	return not SCREENS.has(StringName(id)) or StringName(id) == COLOR
