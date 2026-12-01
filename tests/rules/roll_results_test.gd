## Petits objets de résultat : le total d'un jet de dés (DiceRoll) et le plan
## des gestes d'une action avec les mains (HandsPlan).
extends GdUnitTestSuite


func test_a_dice_roll_totals_its_dice_and_modifier() -> void:
	var rolls: Array[int] = [4, 6]
	var roll := DiceRoll.new(DiceExpression.parse("2d6+3"), rolls)
	assert_int(roll.modifier).is_equal(3)
	assert_int(roll.total).is_equal(13)
	# Sans relance, les dés naturels sont les dés gardés.
	assert_array(roll.natural_rolls).contains_exactly([4, 6])


func test_a_dice_roll_keeps_the_natural_dice_of_great_weapon_fighting() -> void:
	# Great Weapon Fighting : un 1 et un 2 comptent comme des 3 ; les dés
	# naturels restent pour le journal.
	var kept: Array[int] = [3, 3]
	var natural: Array[int] = [1, 2]
	var roll := DiceRoll.new(DiceExpression.parse("2d6+3"), kept, natural)
	assert_int(roll.total).is_equal(9)
	assert_array(roll.natural_rolls).contains_exactly([1, 2])


func test_a_negative_modifier_lowers_the_total() -> void:
	var rolls: Array[int] = [5]
	assert_int(DiceRoll.new(DiceExpression.parse("1d6-1"), rolls).total).is_equal(4)


func test_a_hands_plan_is_possible_without_a_refusal_reason() -> void:
	var plan := HandsPlan.new()
	assert_bool(plan.is_possible()).is_true()
	plan.reason = Action.NO_FREE_HAND
	assert_bool(plan.is_possible()).is_false()
