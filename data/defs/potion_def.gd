## Une potion de soins (SRD « Potion of Healing ») : « As a Bonus Action,
## you can drink it or administer it to another creature within 5 feet of
## yourself. The creature that drinks the magical red fluid in this vial
## regains 2d4 + 2 Hit Points. » Elle se boit une fois : les exemplaires se
## comptent dans Combatant.quantities (voir PotionAction).
class_name PotionDef
extends ItemDef

## PV regagnés par qui la boit.
@export var healing_dice: String = "2d4+2"
