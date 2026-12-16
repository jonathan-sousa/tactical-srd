## Effet joué à l'arrivée dans un passage du récit (PassageDef) : lever ou
## baisser un drapeau, donner un objet à un personnage, faire prendre un
## repos court au groupe (SRD « Short Rest », voir ShortRest).
class_name StoryEffect
extends Resource

enum Kind { SET_FLAG, CLEAR_FLAG, GIVE_ITEM, SHORT_REST }

@export var kind: StoryEffect.Kind = StoryEffect.Kind.SET_FLAG
## Le drapeau, pour SET_FLAG et CLEAR_FLAG.
@export var flag: StringName
## L'objet donné, pour GIVE_ITEM, et le personnage qui le reçoit (id de
## fiche).
@export var item: ItemDef
@export var to: StringName
