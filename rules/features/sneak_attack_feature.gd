## Attaque sournoise du Roublard (SRD « Sneak Attack ») : une fois par tour,
## des dés de dégâts en plus avec une arme de finesse ou à distance (voir
## AttackSequence.sneak_attack_applies).
class_name SneakAttackFeature
extends Feature

## Dés ajoutés aux dégâts (« 1d6 » au niveau 1).
@export var dice: String = "1d6"
