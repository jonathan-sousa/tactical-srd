## Métamagie dans la page Sorts : deux cases à cocher sous les sorts de
## Malevir au niveau 2 ; l'option cochée part avec le sort suivant.
extends "res://tests/helpers/combat_scene_suite.gd"


## Le Guerrier en (2, 0), dans le cône de Mains brûlantes vers l'est ;
## Malevir (niveau 2) en (1, 0) joue d'abord ; le gobelin en (3, 0), à 40 PV.
func _start_metamagic(dice: Array = []) -> void:
	await _start_party([&"fighter_lvl1", &"malevir_lvl2"], [15, 20, 1] + dice)
	var fighter := _state().party()[0]
	_move(fighter, Vector2i(2, 0))
	_move(_state().combatant_at(Vector2i(11, 7)), Vector2i(3, 0))
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_scene.take_command(_malevir())
	_hud().refresh()
	await _settle()


## Un combattant déplacé dans le moteur, et son pion avec lui.
func _move(combatant: Combatant, cell: Vector2i) -> void:
	combatant.cell = cell
	var token: TokenView = _scene.session.tokens[combatant]
	token.cell = cell
	token.position = _board().cell_center(cell)


func _malevir() -> Combatant:
	return _state().party()[1]


func _fighter() -> Combatant:
	return _state().party()[0]


func _goblin() -> Combatant:
	return _state().combatant_at(Vector2i(3, 0))


func _option(option: StringName) -> Button:
	return _scene.session.metamagic_buttons[option]


func _log_text() -> String:
	return (_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()


func test_careful_spell_spares_the_ally_in_the_cone() -> void:
	# Sauvegarde du gobelin : 2 + 2 = 4, ratée ; 3d6 : 3 + 3 + 3.
	await _start_metamagic([2, 3, 3, 3])
	var careful := _option(MetamagicFeature.CAREFUL_SPELL)
	assert_bool(_command_menu().is_in_page(careful)).is_true()
	assert_bool(careful.disabled).is_false()
	careful.pressed.emit()
	await _runner.simulate_frames(1)
	assert_bool(careful.button_pressed).is_true()
	assert_str(_hint()).contains("Sort prudent : choisissez le sort")
	# Trait de feu ne s'y prête pas : grisé.
	assert_bool(_scene.session.spell_buttons.values()[0].disabled).is_true()
	_runner.simulate_key_pressed(KeyMap.SPELL_KEYS[4])
	await _runner.simulate_frames(2)
	_hover().on_cell_hovered(Vector2i(5, 0))
	await _runner.simulate_frames(1)
	assert_str(_tooltip().text()).contains(Texts.AREA_SPARED % _fighter().short_name())
	var hp := _fighter().hp
	_flows().on_cell_clicked(Vector2i(6, 0))
	await _settle()
	assert_int(_fighter().hp).is_equal(hp)
	assert_int(_goblin().hp).is_equal(31)
	assert_int(_malevir().uses_left(Feature.FONT_OF_MAGIC)).is_equal(1)
	assert_str(_scene.session.metamagic).is_empty()
	assert_bool(careful.button_pressed).is_false()
	assert_str(_log_text()).contains(
		(
			"Malevir lance Mains brûlantes en Sort prudent (1 point de sorcellerie, reste 1) : %s est épargné."
			% _fighter().display_name
		)
	)


## Une option cochée se décoche d'un second clic ; Sort accéléré lance
## Trait de feu par l'action bonus, puis Projectile magique est grisé.
func test_quickened_spell_casts_with_the_bonus_action() -> void:
	# Trait de feu : 1 au d20, raté.
	await _start_metamagic([1])
	var quickened := _option(MetamagicFeature.QUICKENED_SPELL)
	quickened.pressed.emit()
	quickened.pressed.emit()
	await _runner.simulate_frames(1)
	assert_str(_scene.session.metamagic).is_empty()
	quickened.pressed.emit()
	await _runner.simulate_frames(1)
	_runner.simulate_key_pressed(KeyMap.SPELL_KEYS[0])
	await _runner.simulate_frames(2)
	_flows().on_cell_clicked(_goblin().cell)
	await _settle()
	assert_bool(_state().bonus_action_used).is_true()
	assert_bool(_state().action_used).is_false()
	assert_int(_malevir().uses_left(Feature.FONT_OF_MAGIC)).is_equal(0)
	assert_bool(quickened.disabled).is_true()
	assert_bool(_scene.session.spell_buttons.values()[3].disabled).is_true()
	assert_bool(_scene.session.spell_buttons.values()[1].disabled).is_false()
	assert_str(_log_text()).contains(
		"Malevir lance Trait de feu en Sort accéléré, par l'action bonus (2 points de sorcellerie, reste 0)."
	)
