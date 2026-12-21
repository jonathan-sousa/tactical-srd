## Sommeil dans la scène de combat : la ligne du sort ouvre la visée d'une
## sphère, centrée sur un coin de case ; la zone s'allume, la bulle dit qui
## elle prend, le clic la lance.
extends "res://tests/helpers/combat_scene_suite.gd"


## Le Guerrier en (0, 0), Malevir (niveau 2) en (1, 0) joue d'abord ; le
## gobelin, déplacé en (3, 0).
func _start_sleep(dice: Array = []) -> Combatant:
	await _start_party([&"fighter_lvl1", &"malevir_lvl2"], [15, 20, 1] + dice)
	var goblin := _state().combatant_at(Vector2i(11, 7))
	goblin.cell = Vector2i(3, 0)
	var token: TokenView = _scene.session.tokens[goblin]
	token.cell = goblin.cell
	token.position = _board().cell_center(goblin.cell)
	_scene.take_command(_state().party()[1])
	_hud().refresh()
	await _settle()
	return goblin


func _sleep_button() -> Button:
	for spell: SpellDef in _scene.session.spell_buttons:
		if spell.id == &"sleep":
			return _scene.session.spell_buttons[spell]
	return null


func test_sleep_aims_a_sphere_then_puts_the_goblin_to_sleep() -> void:
	# Sauvegarde de Sagesse du gobelin : 1, ratée.
	var goblin := await _start_sleep([1])
	var button := _sleep_button()
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.AREA)
	assert_str(_hint()).contains("Sommeil : pointez le centre de la sphère")
	# Sans pointeur sur la case, le centre est son coin haut-gauche.
	_hover().on_cell_hovered(Vector2i(4, 1))
	await _runner.simulate_frames(1)
	assert_array(_board().area_cells).contains_exactly_in_any_order(
		[Vector2i(3, 0), Vector2i(4, 0), Vector2i(3, 1), Vector2i(4, 1)]
	)
	assert_str(_tooltip().text()).contains("rate sa sauvegarde à")
	_flows().on_cell_clicked(Vector2i(4, 1))
	await _settle()
	assert_bool(Effects.has_effect(_state(), goblin, Effect.DROWSY)).is_true()
	var log := (_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()
	assert_str(log).contains("Malevir lance Sommeil (emplacement de niveau 1) : 1 créature dans la zone")
	assert_str(log).contains("contre Sommeil : sauvegarde de Sagesse")
	assert_str(log).contains("engourdi par Sommeil")
