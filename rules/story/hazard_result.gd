## L'issue d'un danger du récit (StoryEffect SAVING_THROW, voir
## StoryRun.save) : le jet de sauvegarde de chaque personnage exposé, les
## dégâts de ceux qui l'ont raté et ceux qui sont tombés à 0 PV.
class_name HazardResult
extends RefCounted

var effect: StoryEffect
## Un jet par personnage exposé, dans l'ordre du groupe.
var saves: Array[StoryTest] = []
## Dégâts lancés une fois pour tous ceux qui ont raté (SRD « Damage
## Rolls » : « roll the damage once for all of them »), 0 sans échec.
var damage: int = 0
## Les personnages tombés à 0 PV (ids de fiche), stabilisés et relevés à
## 1 PV.
var fallen: Array[StringName] = []
