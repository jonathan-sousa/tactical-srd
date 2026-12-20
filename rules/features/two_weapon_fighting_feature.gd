## Style de combat Two-Weapon Fighting (SRD « Fighting Style Feat ») :
## « When you make an extra attack as a result of using a weapon that has
## the Light property, you can add your ability modifier to the damage of
## that attack ». Toujours : c'est un choix sans perte.
class_name TwoWeaponFightingFeature
extends Feature


func adds_off_hand_modifier() -> bool:
	return true
