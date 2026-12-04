## Second souffle du Guerrier (SRD « Second Wind ») : action bonus, regagne
## les PV de `healing_dice` plus son niveau de Guerrier (SecondWindAction).
class_name SecondWindFeature
extends Feature

## Dés de soins, avant le niveau.
@export var healing_dice: String = "1d10"
