## Un combattant a fait un jet de sauvegarde, contre Agripper ou Pousser
## (`reason`) de `source`, contre la zone d'effet d'un sort de `source`
## (AreaSpells.REASON), ou pour garder sa Concentration
## (Concentration.REASON, sans `source`).
class_name SavingThrowRolledEvent
extends CombatEvent

var combatant: Combatant
var ability: Abilities.Ability
## Dé retenu, ou `null` pour un échec automatique (inconscient).
var roll: D20Roll
## Bonus total, abri compris.
var bonus: int
var dc: int
var success: bool
## Échec automatique, sans jet (condition Unconscious).
var auto_failed: bool
## Ce qui a demandé le jet (UnarmedStrikeAction.GRAPPLE_ID,
## Concentration.REASON…).
var reason: StringName
## Qui l'a demandé, `null` pour la Concentration.
var source: Combatant
## Un 1 a été relancé grâce à la Chance du Halfelin.
var lucky: bool = false
## Bonus d'abri compris dans `bonus` (zone d'effet, sauvegarde de
## Dextérité).
var cover: int = 0
## Le d4 de Bénédiction, compris dans `bonus` ; 0 sans Bénédiction.
var blessing: int = 0


func _init(
	p_combatant: Combatant,
	p_ability: Abilities.Ability,
	p_roll: D20Roll,
	p_bonus: int,
	p_dc: int,
	p_success: bool,
	p_reason: StringName,
	p_source: Combatant
) -> void:
	combatant = p_combatant
	ability = p_ability
	roll = p_roll
	bonus = p_bonus
	dc = p_dc
	success = p_success
	auto_failed = p_roll == null
	reason = p_reason
	source = p_source


## Total du jet (0 pour un échec automatique).
func total() -> int:
	return roll.natural + bonus if roll != null else 0
