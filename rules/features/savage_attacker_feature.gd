## Don Savage Attacker (SRD « Origin Feats ») : une fois par tour, quand il
## touche une cible avec une arme, il lance deux fois les dés de dégâts de
## l'arme et garde l'un des deux jets (SavageAttackerWindow).
class_name SavageAttackerFeature
extends Feature


## « when you hit a target with a weapon » : la frappe à mains nues n'est
## pas une arme (et n'a pas de dé).
func rolls_weapon_damage_twice(_state: CombatState, _attacker: Combatant, weapon: WeaponDef) -> bool:
	return not weapon.is_unarmed()
