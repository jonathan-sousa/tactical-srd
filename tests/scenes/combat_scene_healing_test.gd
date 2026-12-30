## Sorts de soins du Clerc dans la scène : la ligne du sort (ou sa touche),
## puis un clic sur la créature à soigner, soi-même compris ; les anneaux
## n'entourent que les alliés blessés ; la bulle dit ce qu'elle regagnerait.
## Mot de guérison coûte l'action bonus, et un seul emplacement par tour.
extends "res://tests/helpers/combat_scene_suite.gd"


## Le Guerrier en (0, 0), Thorgrim en (1, 0), qui joue d'abord ; le
## gobelin au loin. `free_cast` : il garde son Soins sans emplacement
## (Magic Initiate), sinon déjà pris.
func _start_with_cleric(dice: Array = [], free_cast: bool = false) -> void:
	await _start_party([&"fighter_lvl1", &"thorgrim_lvl1"], [15, 20, 1] + dice)
	assert_object(_scene.session.player).is_same(_cleric())
	if not free_cast:
		_cleric().spend_use(Feature.MAGIC_INITIATE_CLERIC)
		_hud().refresh()


func _cleric() -> Combatant:
	return _state().party()[1]


## Ligne d'un sort : Épargner les mourants, Soins, Mot de guérison.
func _spell_button(index: int) -> Button:
	return _scene.session.spell_buttons.values()[index]


func _log_text() -> String:
	return (_scene.get_node("%CombatLog") as RichTextLabel).get_parsed_text()


func test_cure_wounds_heals_the_ally_who_is_clicked() -> void:
	# 2d8 : 4 + 4, + 3 de Sagesse.
	await _start_with_cleric([4, 4])
	var fighter := _fighter()
	fighter.hp = 2
	_hud().refresh()
	_runner.simulate_key_pressed(KeyMap.SPELL_KEYS[2])
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	assert_str(_hint()).contains("Soins : %s" % Texts.HEALING_AIM_STEP)
	# Seul le Guerrier est blessé : il est le seul entouré.
	assert_array(_board().aim_cells).contains_exactly([fighter.cell])
	_hover().on_cell_hovered(fighter.cell)
	await _runner.simulate_frames(1)
	assert_str(_tooltip().text()).contains("Soins : regagne 2d8 + 3 PV (12 en moyenne).")
	_flows().on_cell_clicked(fighter.cell)
	await _settle()
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.NONE)
	assert_int(fighter.hp).is_equal(12)
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(1)
	assert_str(_log_text()).contains("Thorgrim lance Soins sur Guerrier (emplacement de niveau 1) : +10 PV")


func test_the_cleric_can_heal_their_own_wounds() -> void:
	# 2d4 : 1 + 1, + 3.
	await _start_with_cleric([1, 1])
	_cleric().hp = 3
	_hud().refresh()
	_spell_button(3).pressed.emit()
	await _runner.simulate_frames(1)
	assert_array(_board().aim_cells).contains_exactly([_cleric().cell])
	_flows().on_cell_clicked(_cleric().cell)
	await _settle()
	assert_int(_cleric().hp).is_equal(8)
	assert_str(_log_text()).contains("Thorgrim lance Mot de guérison sur soi")


func test_healing_a_downed_ally_wakes_them_up() -> void:
	await _start_with_cleric([2, 2])
	var fighter := _fighter()
	fighter.hp = 0
	_hud().refresh()
	_spell_button(3).pressed.emit()
	await _runner.simulate_frames(1)
	_flows().on_cell_clicked(fighter.cell)
	await _settle()
	assert_int(fighter.hp).is_equal(7)
	assert_str(_log_text()).contains("Guerrier reprend connaissance, à terre.")


func test_healing_word_costs_the_bonus_action_and_its_slot_is_the_only_one() -> void:
	await _start_with_cleric([1, 1])
	_fighter().hp = 2
	_hud().refresh()
	_spell_button(3).mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.COST_BONUS.to_lower())
	_spell_button(3).pressed.emit()
	await _runner.simulate_frames(1)
	_flows().on_cell_clicked(_fighter().cell)
	await _settle()
	assert_bool(_state().bonus_action_used).is_true()
	assert_bool(_state().action_used).is_false()
	# L'action reste, mais pas un second emplacement.
	assert_bool(_spell_button(2).disabled).is_true()
	_spell_button(2).mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.reason(Action.SPELL_SLOT_ALREADY_USED))


func test_spare_the_dying_is_greyed_without_a_dying_creature() -> void:
	await _start_with_cleric()
	assert_bool(_spell_button(0).disabled).is_true()
	_spell_button(0).mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.reason(Action.NOT_DYING))


func test_spare_the_dying_stabilizes_a_dying_ally() -> void:
	await _start_with_cleric()
	var fighter := _fighter()
	fighter.hp = 0
	_hud().refresh()
	assert_bool(_spell_button(0).disabled).is_false()
	_spell_button(0).pressed.emit()
	await _runner.simulate_frames(1)
	assert_array(_board().aim_cells).contains_exactly([fighter.cell])
	_flows().on_cell_clicked(fighter.cell)
	await _settle()
	assert_bool(fighter.stable).is_true()
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_str(_log_text()).contains("Thorgrim lance Épargner les mourants sur Guerrier : stabilisé")


## Magic Initiate : le premier Soins part sans emplacement ; le journal et
## la bulle du sort le disent.
func test_the_first_cure_wounds_takes_no_slot() -> void:
	await _start_with_cleric([1, 1], true)
	_fighter().hp = 2
	_hud().refresh()
	_spell_button(2).mouse_entered.emit()
	await _runner.simulate_frames(1)
	assert_str(_action_tip().text()).contains(Texts.SPELL_FREE_CAST % "Magic Initiate (Clerc)")
	_spell_button(2).pressed.emit()
	await _runner.simulate_frames(1)
	_flows().on_cell_clicked(_fighter().cell)
	await _settle()
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_str(_log_text()).contains("Thorgrim lance Soins sur Guerrier (Magic Initiate, sans emplacement) : +5 PV")


func test_sacred_flame_aims_at_an_enemy_and_shows_the_chance_to_fail() -> void:
	# Sauvegarde du gobelin : 5 + 2 = 7 contre DD 13, ratée ; 1d8 : 6.
	await _start_with_cleric([5, 6])
	var goblin: Combatant = _state().living_enemies_of(_cleric())[0]
	# Au loin (65 ft), il est hors de portée : on le rapproche (son pion,
	# lui, reste où il était).
	goblin.cell = Vector2i(6, 3)
	_hud().refresh()
	_spell_button(1).pressed.emit()
	await _runner.simulate_frames(1)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	_hover().on_cell_hovered(goblin.cell)
	await _runner.simulate_frames(1)
	assert_str(_tooltip().text()).contains("Rate sa sauvegarde de Dextérité (DD 13) à 50 %")
	_flows().on_cell_clicked(goblin.cell)
	await _settle()
	assert_int(goblin.hp).is_equal(goblin.definition.max_hp - 6)
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_str(_log_text()).contains("Thorgrim lance Flamme sacrée sur Gobelin")
	assert_str(_log_text()).contains("Flamme sacrée : 6 = 6 dégâts radiants.")


## Ticket #182 : Bénédiction restait grisée (« Aucun ennemi à portée ») ;
## elle vise des alliés, le lanceur compris, ennemis à portée ou non.
func test_bless_can_be_cast_without_an_enemy_in_range() -> void:
	await _start_with_cleric()
	var bless: Button = null
	for spell: SpellDef in _scene.session.spell_buttons:
		if spell.id == &"bless":
			bless = _scene.session.spell_buttons[spell]
	assert_object(bless).is_not_null()
	assert_bool(bless.disabled).is_false()
	bless.pressed.emit()
	await _runner.simulate_frames(2)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)


## Ticket #201 : recliquer une créature déjà choisie pour Bénédiction
## annulait tout le sort ; elle est retirée, et la visée continue.
func test_a_second_click_on_a_blessed_creature_removes_it() -> void:
	await _start_with_cleric()
	for spell: SpellDef in _scene.session.spell_buttons:
		if spell.id == &"bless":
			_scene.session.spell_buttons[spell].pressed.emit()
	await _runner.simulate_frames(2)
	_flows().on_cell_clicked(_cleric().cell)
	_flows().on_cell_clicked(_cleric().cell)
	await _runner.simulate_frames(1)
	assert_int(_scene.session.mode).is_equal(CombatSession.TargetingMode.MAGIC)
	assert_array(_scene.session.magic_targets).is_empty()
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(2)
	# Les deux alliés choisis, il ne reste personne : le sort part.
	_flows().on_cell_clicked(_fighter().cell)
	_flows().on_cell_clicked(_cleric().cell)
	await _settle()
	assert_int(_cleric().uses_left(Feature.SPELLCASTING)).is_equal(1)
