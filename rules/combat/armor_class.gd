## CA d'un combattant pendant le combat : celle de sa fiche (armure,
## Dextérité, bouclier ; Combatant.armor_class), plus ce que donnent ses effets
## (Bouclier : +5). Les règles et l'écran la demandent ici, pour qu'un
## bonus du moment compte partout.
class_name ArmorClass
extends RefCounted


static func of(state: CombatState, combatant: Combatant) -> int:
	var armor_class := combatant.armor_class()
	if Effects.has_effect(state, combatant, Effect.SHIELDED):
		armor_class += ShieldSpell.ARMOR_CLASS_BONUS
	return armor_class
