## Déplacement restant du tour : un seul propriétaire, Movement. La vitesse
## en cases, et ce qui remet, ajoute, dépense ou coupe le déplacement.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")
const FixedDice := preload("res://tests/helpers/fixed_dice.gd")

var _state: CombatState
var _fighter: Combatant
var _goblin: Combatant


func before_test() -> void:
	var cells: Array[Vector2i] = [Vector2i(6, 1)]
	_state = Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(12, 3), Vector2i(0, 1), cells, [], Fixtures.goblin_warrior()),
		Fixtures.fighter_lvl1()
	)
	# Initiative : le Guerrier commence.
	var dice: Array[int] = [20, 1]
	_state.start(FixedDice.new(dice))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]


@warning_ignore("integer_division")
func test_speed_in_squares_is_the_speed_divided_by_5_feet() -> void:
	assert_int(Movement.FEET_PER_SQUARE).is_equal(5)
	assert_int(Movement.speed_in_squares(_state, _fighter)).is_equal(_fighter.definition.speed_feet / 5)


@warning_ignore("integer_division")
func test_a_slowed_creature_loses_2_squares_of_speed() -> void:
	Effects.add_effect(_state, Effect.new(Effect.SLOWED, _fighter, _goblin, Effect.Expiry.END_OF_SOURCE_TURN))
	assert_int(Movement.speed_in_squares(_state, _fighter)).is_equal(_fighter.definition.speed_feet / 5 - 2)


func test_a_creature_at_0_hp_has_no_speed() -> void:
	_fighter.hp = 0
	assert_int(Movement.speed_in_squares(_state, _fighter)).is_equal(0)


func test_a_turn_starts_with_the_whole_speed() -> void:
	assert_object(_state.active()).is_same(_fighter)
	assert_int(_state.movement_left).is_equal(Movement.speed_in_squares(_state, _fighter))


func test_reset_gives_back_the_whole_speed() -> void:
	Movement.spend_movement(_state, 4)
	Movement.reset_movement(_state, _fighter)
	assert_int(_state.movement_left).is_equal(Movement.speed_in_squares(_state, _fighter))


func test_dash_adds_the_speed_once_more() -> void:
	var speed := Movement.speed_in_squares(_state, _fighter)
	Movement.spend_movement(_state, 1)
	Movement.add_dash(_state, _fighter)
	assert_int(_state.movement_left).is_equal(2 * speed - 1)


func test_spending_removes_squares() -> void:
	var before := _state.movement_left
	Movement.spend_movement(_state, 3)
	assert_int(_state.movement_left).is_equal(before - 3)


func test_being_slowed_mid_turn_removes_2_squares_but_never_below_zero() -> void:
	var before := _state.movement_left
	Movement.slow_movement(_state)
	assert_int(_state.movement_left).is_equal(before - 2)
	Movement.spend_movement(_state, _state.movement_left - 1)
	Movement.slow_movement(_state)
	assert_int(_state.movement_left).is_equal(0)


func test_stopping_leaves_no_movement() -> void:
	Movement.stop_movement(_state)
	assert_int(_state.movement_left).is_equal(0)


## Garde-fou : seul Movement écrit le déplacement restant ; les autres
## classes de règles, et la présentation, passent par ses fonctions. Toute
## affectation compte (=, +=, -=, *=, /=), comme un accès par son nom.
func test_only_movement_writes_the_movement_left() -> void:
	# Dans rules/, n'importe quelle écriture ; ailleurs, celles de l'état
	# du combat (TurnBudget a son propre champ du même nom, pour l'affichage).
	var in_rules := RegEx.create_from_string('movement_left\\s*(=[^=]|[-+*/]=)|"movement_left"')
	var elsewhere := RegEx.create_from_string('state(\\(\\))?\\.movement_left\\s*(=[^=]|[-+*/]=)|"movement_left"')
	for dir: String in ["res://rules", "res://scenes", "res://ui", "res://autoload"]:
		var write := in_rules if dir == "res://rules" else elsewhere
		for path in _scripts(dir):
			if path.ends_with("/board/movement.gd"):
				continue
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if write.search(line) != null and not line.strip_edges().begins_with("#"):
					fail("%s écrit movement_left : %s" % [path, line.strip_edges()])


func _scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.append_array(_scripts(dir_path.path_join(sub_dir)))
	return found


func test_feet_count_in_whole_squares() -> void:
	assert_int(Movement.squares(30)).is_equal(6)
	assert_int(Movement.squares(80)).is_equal(16)
	# Une distance qui ne remplit pas une case ne compte pas.
	assert_int(Movement.squares(7)).is_equal(1)


func test_dash_gives_the_speed_once_more_on_top_of_the_movement_left() -> void:
	var speed := Movement.speed_in_squares(_state, _fighter)
	Movement.spend_movement(_state, 2)
	assert_int(Movement.movement_after_dash(_state, _fighter)).is_equal(2 * speed - 2)
	Movement.add_dash(_state, _fighter)
	assert_int(_state.movement_left).is_equal(2 * speed - 2)


func test_reach_counts_in_squares_at_least_one() -> void:
	var greatsword := Fixtures.greatsword()
	assert_int(Targeting.reach_squares(greatsword)).is_equal(1)
	greatsword.reach_feet = 10
	assert_int(Targeting.reach_squares(greatsword)).is_equal(2)
	greatsword.reach_feet = 0
	assert_int(Targeting.reach_squares(greatsword)).is_equal(1)
