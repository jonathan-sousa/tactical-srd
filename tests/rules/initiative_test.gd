extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _fighter: Combatant
var _goblin: Combatant


func before_test() -> void:
	_fighter = Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	_goblin = Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)


## Classe les jets donnés, un d20 par combattant, dans l'ordre de la liste.
func _order(combatants: Array[Combatant], naturals: Array[int]) -> Array[InitiativeEntry]:
	var entries: Array[InitiativeEntry] = []
	for i in combatants.size():
		var roll := D20Roll.new(Dice.RollMode.NORMAL, [naturals[i]], naturals[i])
		entries.append(InitiativeEntry.new(combatants[i], roll, combatants[i].definition.initiative_bonus))
	return Initiative.sort(entries)


func test_highest_total_goes_first() -> void:
	# Guerrier 5 + 1 = 6, Gobelin 10 + 2 = 12.
	var order := _order([_fighter, _goblin], [5, 10])
	assert_object(order[0].combatant).is_same(_goblin)
	assert_object(order[1].combatant).is_same(_fighter)


func test_entries_record_the_roll() -> void:
	var goblin_entry: InitiativeEntry = _order([_fighter, _goblin], [5, 10])[0]
	assert_int(goblin_entry.roll.natural).is_equal(10)
	assert_int(goblin_entry.bonus).is_equal(2)
	assert_int(goblin_entry.total()).is_equal(12)


func test_tie_puts_player_first() -> void:
	# Guerrier 11 + 1 = 12, Gobelin 10 + 2 = 12. Le Gobelin est passé en
	# premier dans la liste, le Guerrier doit quand même commencer.
	var order := _order([_goblin, _fighter], [10, 11])
	assert_int(order[0].total()).is_equal(order[1].total())
	assert_object(order[0].combatant).is_same(_fighter)


func test_tie_between_same_side_keeps_input_order() -> void:
	var other_goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var order := _order([_goblin, other_goblin], [8, 8])
	assert_object(order[0].combatant).is_same(_goblin)
	assert_object(order[1].combatant).is_same(other_goblin)
