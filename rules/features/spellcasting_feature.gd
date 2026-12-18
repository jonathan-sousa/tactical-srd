## Incantation d'un lanceur de sorts (SRD « Spellcasting », capacité de
## classe de l'Ensorceleur) : les sorts qu'il a préparés, et ses emplacements
## de sort de niveau 1, comptés comme les utilisations d'une capacité
## (`uses`) : un sort lancé en dépense un, le repos long les rend tous
## (« You regain all expended spell slots when you finish a Long Rest »).
##
## La 2.0 s'arrête au niveau 2 : il n'y a que des emplacements de niveau 1,
## et un sort se lance toujours à son niveau.
class_name SpellcastingFeature
extends Feature

## Sorts préparés, que l'on peut lancer avec un emplacement.
@export var spells: Array[SpellDef] = []
