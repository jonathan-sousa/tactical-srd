## Effet joué à l'arrivée dans un passage du récit (PassageDef) : lever ou
## baisser un drapeau, donner un objet à un personnage, faire prendre un
## repos court ou long au groupe (SRD « Short Rest », « Long Rest », voir
## ShortRest et LongRest), remplir ou vider la bourse du groupe.
##
## Les valeurs de `Kind` sont écrites dans les `.tres` : une nouvelle sorte
## s'ajoute à la fin.
class_name StoryEffect
extends Resource

enum Kind { SET_FLAG, CLEAR_FLAG, GIVE_ITEM, SHORT_REST, LONG_REST, GAIN_GOLD, PAY_GOLD }

@export var kind: StoryEffect.Kind = StoryEffect.Kind.SET_FLAG
## Le drapeau, pour SET_FLAG et CLEAR_FLAG.
@export var flag: StringName
## L'objet donné, pour GIVE_ITEM, et le personnage qui le reçoit (id de
## fiche).
@export var item: ItemDef
@export var to: StringName
## Pièces d'or gagnées (GAIN_GOLD) ou payées (PAY_GOLD) ; on ne paie
## jamais plus que la bourse n'en contient.
@export var gold: int = 0
