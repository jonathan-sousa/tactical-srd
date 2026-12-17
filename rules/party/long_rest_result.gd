## Ce qu'un personnage a récupéré pendant un repos long (voir LongRest).
class_name LongRestResult
extends RefCounted

## Identifiant de la fiche (CharacterDef.id).
var member_id: StringName
## PV regagnés.
var healed: int = 0
## Capacités dont des utilisations sont revenues.
var regained: Array[Feature] = []
## Charges regagnées à l'aube, par id d'objet magique.
var recharged: Dictionary[StringName, int] = {}
