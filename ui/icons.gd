## Icônes du menu de commandes : une par action et par option à mains
## nues ; et les pictogrammes des effets (bulles et fiches des combattants).
## Elles viennent d'une planche (assets/icons/commands.png), une bande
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
	InnateSorceryAction.ID: 33,
	ActionSurgeAction.ID: 38,
	DivineSparkAction.ID: 39,
	CreateSpellSlotAction.ID: 40,
	ConvertSpellSlotAction.ID: 41,
	MetamagicFeature.CAREFUL_SPELL: 42,
	MetamagicFeature.QUICKENED_SPELL: 43,
	TurnUndeadAction.ID: 44,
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
	MoveAction.ID: 24,
	StudyAction.ID: 25,
	InfluenceAction.ID: 26,
	MagicAction.ID: 28,
	PotionAction.ID: 36,
	CastSpellAction.ID: 29,
}

## Pictogrammes des effets (assets/icons/effects.png) : une bande de tuiles
## de 32 px du même 1-Bit Pack, dans l'ordre de cette table.
const EFFECT_SHEET: Texture2D = preload("res://assets/icons/effects.png")
const EFFECT_INDEX: Dictionary[StringName, int] = {
	Effect.DODGING: 0,
	Effect.DISENGAGED: 1,
	Effect.SAPPED: 2,
	Effect.SLOWED: 3,
	Effect.HIDDEN: 4,
	Effect.PRONE: 5,
	Effect.VEXED: 6,
	Effect.HELPED: 7,
	Effect.ASSISTED: 8,
	Effect.CONCENTRATING: 9,
	Effect.GRAPPLED: 10,
	Effect.READIED: 11,
	Effect.SHOCKED: 12,
	Effect.SHIELDED: 13,
	Effect.GUIDED: 14,
	Effect.INNATE_SORCERY: 15,
	Effect.POISONED: 16,
	Effect.CHARMED: 17,
	Effect.FRIGHTENED: 18,
	Effect.BLESSED: 19,
	Effect.SHIELD_OF_FAITH: 20,
	Effect.DROWSY: 21,
	Effect.ASLEEP: 22,
	Effect.TURNED: 23,
	Effect.PARALYZED: 24,
	Effect.COMMANDED: 25,
}

static var _cache: Dictionary[StringName, Texture2D] = {}
static var _effect_cache: Dictionary[StringName, Texture2D] = {}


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
		_cache[id] = Art.texture(atlas)
	return _cache[id]


## Pictogramme d'un effet (Effect), ou `null` s'il n'en a pas.
static func effect(id: StringName) -> Texture2D:
	if not EFFECT_INDEX.has(id):
		return null
	if not _effect_cache.has(id):
		var atlas := AtlasTexture.new()
		atlas.atlas = EFFECT_SHEET
		atlas.region = Rect2(EFFECT_INDEX[id] * SIZE, 0, SIZE, SIZE)
		_effect_cache[id] = Art.texture(atlas)
	return _effect_cache[id]


## Icône d'une attaque : celle de l'option à mains nues `unarmed_mode`, ou
## celle de l'arme. `null` s'il n'y en a pas.
static func of_attack(weapon: WeaponDef, unarmed_mode: StringName) -> Texture2D:
	if not weapon.is_unarmed():
		return Art.texture(weapon.icon)
	return of(unarmed_mode) if has_icon(unarmed_mode) else null
