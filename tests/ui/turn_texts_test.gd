## Bandeau des tours : qui joue, et ce que va faire un ennemi, avant qu'il
## agisse.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")


func _goblin() -> Combatant:
	var goblin := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY)
	goblin.number = 2
	goblin.cell = Vector2i(3, 2)
	return goblin


func _fighter() -> Combatant:
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	fighter.cell = Vector2i(2, 2)
	return fighter


func test_turn_title_uses_the_short_name() -> void:
	assert_str(TurnTexts.turn_title(_goblin())).is_equal("Tour de %s" % _goblin().short_name())


func test_an_attack_names_its_target_and_weapon() -> void:
	var goblin := _goblin()
	var fighter := _fighter()
	var attack := AttackAction.new(goblin, fighter)
	assert_str(TurnTexts.intent(attack)).is_equal(
		"Attaque %s (%s)" % [fighter.short_name(), attack.weapon.display_name]
	)
	assert_array(TurnTexts.intent_cells(attack)).is_equal([fighter.cell])


func test_a_move_shows_its_destination() -> void:
	var move := MoveAction.new(_goblin(), Vector2i(5, 4))
	assert_str(TurnTexts.intent(move)).is_equal(TurnTexts.MOVE)
	assert_array(TurnTexts.intent_cells(move)).is_equal([Vector2i(5, 4)])


func test_actions_without_target_use_the_command_menu_names() -> void:
	var goblin := _goblin()
	assert_str(TurnTexts.intent(HideAction.new(goblin, true))).is_equal(Texts.ACTION_NAMES[HideAction.ID])
	assert_str(TurnTexts.intent(SearchAction.new(goblin))).is_equal(Texts.ACTION_NAMES[SearchAction.ID])
	var dodge := StandardAction.new(goblin, StandardAction.DODGE)
	assert_str(TurnTexts.intent(dodge)).is_equal(Texts.ACTION_NAMES[StandardAction.DODGE])
	assert_array(TurnTexts.intent_cells(dodge)).is_empty()


func test_ending_the_turn_announces_nothing() -> void:
	assert_str(TurnTexts.intent(EndTurnAction.new(_goblin()))).is_empty()
