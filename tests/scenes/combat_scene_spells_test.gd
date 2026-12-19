## Page Sorts du menu de commandes : seulement pour un lanceur de sorts ; un
## sort se lance d'une ligne (ou de sa touche), puis d'un clic par
## fléchette, ou d'un seul clic pour un sort à jet d'attaque ; la fiche du
## personnage compte ses emplacements.
extends "res://tests/helpers/combat_scene_suite.gd"


## Le Guerrier et l'Ensorceleur ; `sorcerer_first` : l'Ensorceleur joue
## d'abord. Le gobelin, au loin, a 40 PV.
func _start_with_sorcerer(sorcerer_first: bool, dice: Array = []) -> void:
	var initiative: Array = [15, 20, 1] if sorcerer_first else [20, 15, 1]
	await _start_party([&"fighter_lvl1", &"sorcerer_lvl1"], initiative + dice)
	var goblin := _state().combatant_at(Vector2i(11, 7))
	goblin.definition.max_hp = 40
	goblin.hp = 40


func _sorcerer() -> Combatant:
	return _state().party()[1]


## Ligne d'un sort : Trait de feu, Rayon de givre, Poigne électrique, puis
## Projectile magique (3, par défaut).
func _spell_button(index: int = 3) -> Button:
	return _scene.session.spell_buttons.values()[index]


func _resources_text() -> String:
	var panel := _scene.get_node("%CharacterPanel") as CharacterPanel
	return (panel.get_node("%ResourcesLabel") as RichTextLabel).get_parsed_text()


func test_the_spells_page_is_only_for_a_spellcaster() -> void:
	await _start_with_sorcerer(false)
	var menu := _command_menu()
	assert_bool(menu.spells_button.visible).is_false()
	_scene.take_command(_sorcerer())
	_hud().refresh()
	assert_bool(menu.spells_button.visible).is_true()
	assert_bool(menu.is_in_page(_spell_button())).is_true()
	var names: Array[String] = []
	for index in 4:
		names.append(_spell_button(index).text)
		assert_str(_badge(_spell_button(index))).is_equal(KeyMap.physical_label(KeyMap.SPELL_KEYS[index]))
	assert_array(names).contains_exactly(["Trait de feu", "Rayon de givre", "Poigne électrique", "Projectile magique"])
	assert_str(_resources_text()).contains("%s : 2 / 2" % Texts.SPELL_SLOTS)


func test_a_spell_is_cast_from_its_key_then_one_click_per_dart() -> void:
	# Trois fléchettes de 1d4 + 1 : 2 + 1 chacune, 9 dégâts.
	await _start_with_sorcerer(true, [2, 2, 2])
	assert_object(_scene.session.player).is_same(_sorcerer())
	_runner.simulate_key_pressed(KeyMap.SPELL_KEYS[3])
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	assert_str(_hint()).contains("Projectile magique : fléchette 1 / 3")
	var goblin := _state().combatant_at(Vector2i(11, 7))
	# Toute créature en vue : le gobelin, et aussi le Guerrier.
	assert_array(_board().aim_cells).contains_exactly_in_any_order([goblin.cell, _state().party()[0].cell])
	for dart in 2:
		_flows().on_cell_clicked(goblin.cell)
		await _runner.simulate_frames(1)
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_object(_scene.session.magic_spell).is_null()
	assert_int(goblin.hp).is_equal(31)
	assert_int(_sorcerer().uses_left(Feature.SPELLCASTING)).is_equal(1)
	assert_str(_resources_text()).contains("%s : 1 / 2" % Texts.SPELL_SLOTS)
	assert_bool(_spell_button().disabled).is_true()


func test_without_a_slot_the_line_is_greyed_with_its_reason() -> void:
	await _start_with_sorcerer(true)
	_sorcerer().spend_use(Feature.SPELLCASTING)
	_sorcerer().spend_use(Feature.SPELLCASTING)
	_hud().refresh()
	assert_bool(_spell_button().disabled).is_true()
	_spell_button().mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.reason(Action.NO_USES_LEFT))
	# Les sorts mineurs restent : ils ne dépensent pas d'emplacement.
	assert_bool(_spell_button(0).disabled).is_false()


## Trait de feu : sa touche, puis un seul clic ; la bulle de la cible donne
## la chance de toucher, comme pour une arme.
func test_a_cantrip_is_cast_from_its_key_then_one_click() -> void:
	# Jet d'attaque 15 (+4 = 19 contre CA 15), 1d10 : 7.
	await _start_with_sorcerer(true, [15, 7])
	_runner.simulate_key_pressed(KeyMap.SPELL_KEYS[0])
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	assert_str(_hint()).contains("Trait de feu : cliquez une cible")
	var goblin := _state().combatant_at(Vector2i(11, 7))
	_hover().on_cell_hovered(goblin.cell)
	await _runner.simulate_frames(1)
	assert_str(_tooltip().text()).contains("pour toucher")
	assert_str(_tooltip().text()).contains("Trait de feu")
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_int(goblin.hp).is_equal(33)
	assert_int(_sorcerer().uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_str((_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()).contains(
		"Ensorceleur lance (Trait de feu)"
	)


## Poigne électrique sans ennemi au contact : la ligne est grisée, et sa
## bulle dit pourquoi.
func test_a_touch_spell_without_an_enemy_in_reach_is_greyed() -> void:
	await _start_with_sorcerer(true)
	assert_bool(_spell_button(2).disabled).is_true()
	_spell_button(2).mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.SPELL_NO_TARGET)
	assert_str(_action_tip().text()).contains("au contact")


## Ses deux dagues lancées, l'Ensorceleur n'a plus d'arme : il attaquera à
## mains nues.
func test_without_any_weapon_left_the_attack_is_unarmed() -> void:
	await _start_with_sorcerer(true)
	_sorcerer().held.clear()
	_sorcerer().quantities[&"dagger"] = 0
	_hud().refresh()
	assert_bool(_scene.session.weapon.is_unarmed()).is_true()
