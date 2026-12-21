## Un test d20 en cours : jet d'attaque, test de caractéristique, jet de
## sauvegarde (contre la mort, contre Agripper ou Pousser) ou initiative. Le dé est lancé, mais son
## lanceur peut encore le changer avant que la suite ne se joue :
## - Chance du Halfelin, sur un 1 (« you can reroll the die, and you must
##   use the new roll ») ;
## - Inspiration héroïque (« reroll any die immediately after rolling it »).
##
## Chaque possibilité ouvre une décision (LuckWindow, InspirationWindow) ;
## une fois tranchée, D20Tests.resume reprend le test, puis `finish` joue
## la suite avec le dé définitif.
class_name D20Test
extends RefCounted

enum Kind { ATTACK, ABILITY_CHECK, SAVING_THROW, INITIATIVE }

## Ce qui est testé, pour les textes (une compétence : son id de
## CharacterDef, ATHLETICS…).
const ATTACK := &"attack"
const DEATH_SAVE := &"death_save"
const INITIATIVE := &"initiative"
const STRENGTH_SAVE := &"strength_save"
const DEXTERITY_SAVE := &"dexterity_save"
const CONSTITUTION_SAVE := &"constitution_save"
const INTELLIGENCE_SAVE := &"intelligence_save"
const WISDOM_SAVE := &"wisdom_save"
const CHARISMA_SAVE := &"charisma_save"
## Les jets de sauvegarde, dans l'ordre de Abilities.Ability.
const SAVE_LABELS: Array[StringName] = [
	STRENGTH_SAVE, DEXTERITY_SAVE, CONSTITUTION_SAVE, INTELLIGENCE_SAVE, WISDOM_SAVE, CHARISMA_SAVE
]

## Celui qui lance le dé ; `null` hors combat (StoryTest, qui pose lui-même
## les questions de la Chance et de l'Inspiration).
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
## L'Esprit tactique a été proposé (et pris ou non).
var tactical_mind_used := false
## Le d10 de l'Esprit tactique, compté dans `bonus` ; 0 sans lui.
var tactical_mind_roll := 0
## La suite du test, une fois le dé définitif, qui reçoit le test lui-même
## (`is_success`, `is_lucky`) : Callable(test: D20Test, dice: Dice) ->
## Array[CombatEvent]. Elle ne doit pas garder le test dans sa fermeture :
## le test et elle se retiendraient l'un l'autre (cycle de références que
## RefCounted ne libère jamais).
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


## Le nom du jet de sauvegarde d'une caractéristique (DEXTERITY_SAVE…).
static func save_label(ability: Abilities.Ability) -> StringName:
	return SAVE_LABELS[ability]


func total() -> int:
	return roll.natural + bonus


## Chance de réussir un test sans réussite ni échec automatique (test de
## caractéristique, jet de sauvegarde) : `bonus` contre `dc`, de 0.0 à 1.0.
static func success_chance(bonus: int, dc: int, mode: Dice.RollMode) -> float:
	var single := clampi(21 - (dc - bonus), 0, 20) / 20.0
	# Note GDScript : `match` est le `case … when` de Ruby ; sans branche qui
	# convient, l'exécution continue après le bloc.
	match mode:
		Dice.RollMode.ADVANTAGE:
			return 1.0 - (1.0 - single) * (1.0 - single)
		Dice.RollMode.DISADVANTAGE:
			return single * single
	return single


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


## La Chance du Halfelin a-t-elle relancé un dé de ce test ?
func is_lucky() -> bool:
	return roll.luck_rerolls > 0


## Relancer un d20 qui montre 1 peut-il changer le résultat (Chance du
## Halfelin) ? Il faut que le dé retenu soit un 1, et, avec le désavantage,
## que l'autre dé ne soit pas un 1 lui aussi.
func has_a_one_to_reroll() -> bool:
	if roll.natural != 1:
		return false
	return mode != Dice.RollMode.DISADVANTAGE or roll.rolls.count(1) == 1


## Ajoute le d10 de l'Esprit tactique au test (« add the number rolled to
## the ability check »).
func add_tactical_mind(dice: Dice) -> void:
	tactical_mind_used = true
	tactical_mind_roll = dice.roll_die(10)
	bonus += tactical_mind_roll


## Relance un d20 qui montre 1 (Chance du Halfelin : « you can reroll the
## die, and you must use the new roll »).
func reroll_one(dice: Dice) -> void:
	var rolls: Array[int] = []
	rolls.assign(roll.rolls)
	rolls[rolls.find(1)] = dice.roll_die(20)
	_set_rolls(rolls)
	roll.luck_rerolls += 1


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
