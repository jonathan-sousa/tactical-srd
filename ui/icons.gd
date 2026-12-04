## Icônes de la barre de commandes : une par action et par option à mains
## nues. Elles viennent d'une planche (assets/icons/commands.png), une bande
## de tuiles de 32 px : le 1-Bit Pack de Kenney. La planche garde aussi les
## icônes des objets (armes de Tiny Dungeon, baguette), mais chaque objet
## désigne la sienne dans son .tres (ItemDef.icon).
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
	SecondWindAction.ID: 4,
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
	SetLethalAction.ID: 23,
	ReadyAction.MOVE: 24,
	StudyAction.ID: 25,
	InfluenceAction.ID: 26,
	MagicAction.ID: 28,
}

static var _cache: Dictionary[StringName, Texture2D] = {}


static func has_icon(id: StringName) -> bool:
	return INDEX.has(id)


## Icône d'une action ou d'une option à mains nues (par son id).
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


## Icône d'une attaque : celle de l'option à mains nues `unarmed_mode`, ou
## celle de l'arme. `null` s'il n'y en a pas.
static func of_attack(weapon: WeaponDef, unarmed_mode: StringName) -> Texture2D:
	if not weapon.is_unarmed():
		return weapon.icon
	return of(unarmed_mode) if has_icon(unarmed_mode) else null
