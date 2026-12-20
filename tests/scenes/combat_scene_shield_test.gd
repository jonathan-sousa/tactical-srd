## Bouclier dans la scène : l'Ensorceleur s'éloigne d'un gobelin, qui le
## frappe d'une attaque d'opportunité ; touché, il se voit demander s'il
## lance Bouclier (O / N), avec ce que deviendrait l'attaque.
extends "res://tests/helpers/combat_scene_suite.gd"


func _question() -> String:
	return (_scene.get_node("%DecisionQuestionLabel") as RichTextLabel).get_parsed_text()


func _sorcerer() -> Combatant:
	return _state().combatants[0]


## Malevir seul, qui joue d'abord ; le gobelin à son contact. Il marche
## vers (0, 3) : l'attaque d'opportunité fait `attack` au d20. Son Bouclier
## sans emplacement (Magic Initiate) est déjà pris.
func _sorcerer_is_hit(attack: Array) -> ShieldWindow:
	Settings.automatic_choices = false
	await _start_party([&"malevir_lvl1"], [20, 1] + attack)
	assert_object(_state().active()).is_same(_sorcerer())
	_sorcerer().spend_use(Feature.MAGIC_INITIATE_WIZARD)
	_put_goblin_next_to_fighter()
	_flows().on_cell_clicked(Vector2i(0, 3))
	await _settle()
	assert_bool(_reaction_panel().visible).is_true()
	var window := _state().pending as ShieldWindow
	assert_object(window).is_not_null()
	assert_str(_question()).is_equal(PromptTexts.shield_prompt(window))
	return window


func _until_answered() -> void:
	for _frame: int in 50:
		await _runner.simulate_frames(1, 20)
		if not _reaction_panel().visible and (_state().pending == null or _state().over):
			return
	fail("La question reste ouverte.")


func test_shield_answered_yes_turns_the_hit_into_a_miss() -> void:
	# 10 + 4 = 14 contre CA 11 : touché ; avec Bouclier, CA 16.
	await _sorcerer_is_hit([10])
	assert_str(_question()).contains("CA 16 jusqu'à votre prochain tour : %s" % Texts.SHIELD_MISSES)
	_runner.simulate_key_pressed(KEY_O)
	await _until_answered()
	await _settle()
	assert_int(_sorcerer().hp).is_equal(9)
	assert_bool(Effects.has_effect(_state(), _sorcerer(), Effect.SHIELDED)).is_true()
	assert_object(_sorcerer().cell).is_equal(Vector2i(0, 3))
	var log := (_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()
	assert_str(log).contains("Malevir lance Bouclier (réaction, emplacement de niveau 1) : CA 16")
	var panel := _scene.get_node("%CharacterPanel") as CharacterPanel
	assert_str((panel.get_node("%HpLabel") as RichTextLabel).get_parsed_text()).contains("CA : 16")


func test_shield_answered_no_lets_the_attack_hit() -> void:
	# 1d6 + 2 : 3 + 2.
	await _sorcerer_is_hit([10, 3])
	_runner.simulate_key_pressed(KEY_N)
	await _until_answered()
	await _settle()
	assert_int(_sorcerer().hp).is_equal(4)
	assert_int(_sorcerer().uses_left(Feature.SPELLCASTING)).is_equal(2)
