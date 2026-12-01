## Un test d20 en cours : jet d'attaque, test de caractéristique, jet de
## sauvegarde (contre la mort, contre Agripper ou Pousser) ou initiative. Le dé est lancé, mais son
## lanceur peut encore le changer avant que la suite ne se joue :
## - Chance du Halfelin, sur un 1 (« you can reroll the die, and you must
##   use the new roll ») ;
## - Inspiration héroïque (« reroll any die immediately after rolling it »).
##
## Chaque possibilité ouvre une décision (LuckWindow, InspirationWindow) ;
## une fois tranchée, CombatState.continue_test reprend le test, puis
## `finish` joue la suite avec le dé définitif.
class_name D20Test
extends RefCounted

enum Kind { ATTACK, ABILITY_CHECK, SAVING_THROW, INITIATIVE }

## Ce qui est testé, pour les textes.
const ATTACK := &"attack"
const STEALTH := &"stealth"
const PERCEPTION := &"perception"
const MEDICINE := &"medicine"
const DEATH_SAVE := &"death_save"
const INITIATIVE := &"initiative"
const STRENGTH_SAVE := &"strength_save"
const DEXTERITY_SAVE := &"dexterity_save"
const ATHLETICS := &"athletics"
const ACROBATICS := &"acrobatics"
const ARCANA := &"arcana"
const INTIMIDATION := &"intimidation"
const PERSUASION := &"persuasion"
const CONSTITUTION_SAVE := &"constitution_save"

var combatant: Combatant
var kind: Kind
var label: StringName
var mode: Dice.RollMode
var bonus: int
## Nombre à atteindre (CA, DD), 0 s'il n'y en a pas (initiative).
var target_number: int
var roll: D20Roll
## La Chance du Halfelin a été proposée (et prise ou non).
var luck_used := false
## L'Inspiration héroïque a été proposée (et prise ou non).
var inspiration_used := false
## La suite du test, une fois le dé définitif :
## Callable(roll: D20Roll, dice: Dice) -> Array[CombatEvent].
var finish: Callable


func _init(
	p_combatant: Combatant, p_kind: Kind, p_label: StringName, p_mode: Dice.RollMode, p_bonus: int, p_target_number: int
) -> void:
	combatant = p_combatant
	kind = p_kind
	label = p_label
	mode = p_mode
	bonus = p_bonus
	target_number = p_target_number


func total() -> int:
	return roll.natural + bonus


## Le test est-il réussi avec le dé actuel ? Une attaque touche toujours sur
## un 20 naturel et rate toujours sur un 1. Sans nombre à atteindre
## (initiative), il n'y a pas d'échec.
func is_success() -> bool:
	if target_number <= 0:
		return true
	if kind == Kind.ATTACK:
		if roll.is_natural_20():
			return true
		if roll.is_natural_1():
			return false
	return total() >= target_number


## Un des d20 lancés montre-t-il un 1 (Chance du Halfelin) ?
func has_a_one() -> bool:
	return roll.rolls.has(1)


## Relance chaque d20 qui montre un 1 (Chance du Halfelin) ; le nouveau jet
## s'impose. Renvoie le nombre de dés relancés.
func reroll_ones(dice: Dice) -> int:
	var rolls: Array[int] = []
	rolls.assign(roll.rolls)
	var count := 0
	for i in rolls.size():
		if rolls[i] == 1:
			rolls[i] = dice.roll_die(20)
			count += 1
	_set_rolls(rolls)
	roll.luck_rerolls += count
	return count


## Relance un d20 (Inspiration héroïque) : avec avantage ou désavantage, le
## plus bas, le seul qui peut améliorer le résultat. Renvoie [ancien, nouveau].
func reroll_lowest(dice: Dice) -> Array[int]:
	var rolls: Array[int] = []
	rolls.assign(roll.rolls)
	var lowest := 0 if rolls.size() == 1 or rolls[0] <= rolls[1] else 1
	var old := rolls[lowest]
	rolls[lowest] = dice.roll_die(20)
	var luck := roll.luck_rerolls
	_set_rolls(rolls)
	roll.luck_rerolls = luck
	return [old, rolls[lowest]]


func _set_rolls(rolls: Array[int]) -> void:
	var kept := rolls[0]
	if rolls.size() > 1:
		kept = maxi(rolls[0], rolls[1]) if mode == Dice.RollMode.ADVANTAGE else mini(rolls[0], rolls[1])
	var luck := roll.luck_rerolls
	roll = D20Roll.new(mode, rolls, kept)
	roll.luck_rerolls = luck
