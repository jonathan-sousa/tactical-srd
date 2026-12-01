## Icônes de la barre de commandes : une par action, par option à mains nues
## et par arme. Elles viennent toutes d'une planche (assets/icons/commands.png),
## une bande de tuiles de 32 px : le 1-Bit Pack de Kenney pour les actions
## (et l'option Assommer, après les armes), les armes de Tiny Dungeon (les
## mêmes qu'au sol) pour les armes.
##
## Les tuiles d'origine font 16 px ; la planche est déjà agrandie ×2, sans
## lissage, pour que les pixels restent nets.
class_name Icons
extends RefCounted

const SHEET: Texture2D = preload("res://assets/icons/commands.png")
const SIZE := 32

## Place de chaque icône dans la planche, de gauche à droite.
const INDEX: Dictionary[StringName, int] = {
	StandardAction.DASH: 0,
	StandardAction.DISENGAGE: 1,
	StandardAction.DODGE: 2,
	HideAction.ID: 3,
	Texts.SECOND_WIND_ID: 4,
	SearchAction.ID: 5,
	InteractAction.PICK_UP_ID: 6,
	StandUpAction.ID: 7,
	EscapeGrappleAction.ID: 8,
	ReleaseGrappleAction.ID: 9,
	ReadyAction.ID: 10,
	HelpAction.ID: 11,
	InteractAction.ID: 12,
	WeaponDef.UNARMED_STRIKE: 13,
	UnarmedStrikeAction.GRAPPLE_ID: 14,
	UnarmedStrikeAction.SHOVE_ID: 15,
	&"shortbow": 16,
	&"dagger": 17,
	&"shortsword": 18,
	&"scimitar": 19,
	&"greatsword": 20,
	&"flail": 21,
	&"javelin": 22,
	Texts.KNOCK_OUT_ID: 23,
	ReadyAction.MOVE: 24,
	StudyAction.ID: 25,
	InfluenceAction.ID: 26,
	&"wand_of_magic_missiles": 27,
	MagicAction.ID: 28,
}

static var _cache: Dictionary[StringName, Texture2D] = {}


static func has_icon(id: StringName) -> bool:
	return INDEX.has(id)


## Icône d'une action, d'une option à mains nues ou d'une arme (par son id).
##
## Note Godot : une AtlasTexture affiche une région d'une autre texture. Elle
## s'utilise partout où une texture est attendue (ici, l'icône d'un bouton).
static func of(id: StringName) -> Texture2D:
	if not _cache.has(id):
		var atlas := AtlasTexture.new()
		atlas.atlas = SHEET
		atlas.region = Rect2(INDEX[id] * SIZE, 0, SIZE, SIZE)
		_cache[id] = atlas
	return _cache[id]
