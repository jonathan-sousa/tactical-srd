## La presse (Mort à Freeport, partie I) : des racoleurs qui frappent pour
## assommer (`EncounterDef.lethal`), qui fuient dès que trois d'entre eux
## sont hors de combat (`EncounterDef.flee_threshold`), et leur chef, au
## bloc du Tough (Pack Tactics).
extends "res://tests/helpers/rules_suite.gd"


## Le Guerrier en (2, 2), le Roublard en (2, 4) ; un racoleur par case de
## `cells`, dans l'ordre. Initiative : les racoleurs d'abord, dans l'ordre,
## puis le Guerrier et le Roublard.
func _press(cells: Array[Vector2i], lethal: bool = false, flee_threshold: int = 0) -> Array[Combatant]:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 4)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, cells, [], Fixtures.press_ganger())
	encounter.lethal = lethal
	encounter.flee_threshold = flee_threshold
	# Sans Alert : pas de question d'initiative.
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	var definitions: Array[CharacterDef] = [Fixtures.fighter_lvl1(), rogue]
	_state = CombatState.create_party(encounter, definitions)
	var initiative: Array = [3, 2]
	for i in cells.size():
		initiative.append(20 - i)
	_state.start(_dice(initiative))
	var gangers: Array[Combatant] = []
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			gangers.append(combatant)
	return gangers


func _fighter() -> Combatant:
	return _state.party()[0]


func _rogue() -> Combatant:
	return _state.party()[1]


func _club(ganger: Combatant) -> WeaponDef:
	return ganger.definition.weapon_by_id(&"club")


func test_the_press_gang_strikes_to_knock_out() -> void:
	var gangers := _press([Vector2i(3, 2)])
	assert_bool(gangers[0].lethal).is_false()
	_fighter().hp = 2
	# 19 + 2 touche ; 1d4 : 4.
	_run(AttackAction.new(gangers[0], _fighter(), _club(gangers[0])), [19, 4])
	assert_int(_fighter().hp).is_equal(1)
	assert_bool(_fighter().knocked_out).is_true()
	assert_bool(_fighter().is_dying()).is_false()


func test_other_encounters_still_strike_to_kill() -> void:
	var gangers := _press([Vector2i(3, 2)], true)
	assert_bool(gangers[0].lethal).is_true()
	_fighter().hp = 2
	_run(AttackAction.new(gangers[0], _fighter(), _club(gangers[0])), [19, 4])
	assert_int(_fighter().hp).is_equal(0)
	assert_bool(_fighter().is_dying()).is_true()


func test_the_press_gang_leaves_a_knocked_out_character_alone() -> void:
	var gangers := _press([Vector2i(3, 3)])
	HitPoints.apply_damage(_state, _fighter(), 99, DamageType.Type.BLUDGEONING, false, false, true)
	assert_bool(_fighter().knocked_out).is_true()
	# Au contact des deux, il frappe le Roublard, debout, pas le Guerrier.
	var action := EnemyAI.next_action(_state, gangers[0])
	assert_object(action).is_instanceof(AttackAction)
	assert_object((action as AttackAction).target).is_same(_rogue())


func test_everyone_knocked_out_is_a_defeat() -> void:
	_press([Vector2i(3, 3)])
	HitPoints.apply_damage(_state, _fighter(), 99, DamageType.Type.BLUDGEONING, false, false, true)
	var events := HitPoints.apply_damage(_state, _rogue(), 99, DamageType.Type.BLUDGEONING, false, false, true)
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.ENEMY)
	assert_bool(_has_event(events, CombatEndedEvent)).is_true()


func test_the_rest_flee_once_three_are_down() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 4), Vector2i(8, 6), Vector2i(10, 3)]
	var gangers := _press(cells, false, 3)
	HitPoints.apply_damage(_state, gangers[0], 99, DamageType.Type.SLASHING)
	HitPoints.apply_damage(_state, gangers[1], 99, DamageType.Type.SLASHING, false, false, true)
	assert_bool(_state.over).is_false()
	assert_int(_state.combatants.size()).is_equal(7)
	var events := HitPoints.apply_damage(_state, gangers[2], 99, DamageType.Type.SLASHING)
	var fled := _events_of(events, EnemiesFledEvent)
	assert_int(fled.size()).is_equal(1)
	assert_array((fled[0] as EnemiesFledEvent).combatants).contains_exactly([gangers[3], gangers[4]])
	assert_bool(_state.combatants.has(gangers[3])).is_false()
	(
		assert_bool(_state.initiative.any(func(entry: InitiativeEntry) -> bool: return entry.combatant == gangers[4]))
		. is_false()
	)
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


func test_without_a_threshold_they_fight_to_the_last() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 4), Vector2i(8, 6)]
	var gangers := _press(cells)
	for i in 3:
		HitPoints.apply_damage(_state, gangers[i], 99, DamageType.Type.SLASHING)
	assert_bool(_state.combatants.has(gangers[3])).is_true()
	assert_bool(_state.over).is_false()


## Le dernier tombe pendant le tour d'un autre racoleur (une attaque
## d'opportunité, par exemple) : celui-ci s'enfuit, et si un personnage
## meurt encore, le combat continue au tour suivant.
func test_a_ganger_fleeing_during_its_turn_hands_the_turn_over() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 4), Vector2i(8, 6)]
	var gangers := _press(cells, true, 3)
	_rogue().hp = 0
	HitPoints.apply_damage(_state, gangers[0], 99, DamageType.Type.SLASHING)
	HitPoints.apply_damage(_state, gangers[1], 99, DamageType.Type.SLASHING)
	_end_turns_until(gangers[3])
	_state.current_dice = _dice([10])
	var events := HitPoints.apply_damage(_state, gangers[2], 99, DamageType.Type.SLASHING)
	assert_bool(_has_event(events, EnemiesFledEvent)).is_true()
	assert_bool(_has_event(events, AftermathStartedEvent)).is_true()
	assert_bool(_state.over).is_false()
	# Le Roublard (initiative 2 + 3) joue avant le Guerrier (3 + 1) : son tour
	# commence par son jet contre la mort (10).
	assert_object(_state.active()).is_same(_rogue())
	assert_bool(_has_event(events, DeathSaveRolledEvent)).is_true()


## Pack Tactics (Tough) : avantage si un allié, debout, est à 5 ft de la
## cible.
func test_the_boss_has_pack_tactics() -> void:
	var encounter := Fixtures.encounter(Vector2i(12, 8), Vector2i(2, 2), [Vector2i(3, 2)], [], Fixtures.press_boss())
	var ganger := EnemyPlacement.new()
	ganger.character = Fixtures.press_ganger()
	ganger.cell = Vector2i(8, 6)
	encounter.enemies.append(ganger)
	_state = Fixtures.solo_combat(encounter, Fixtures.fighter_lvl1())
	_state.start(_dice([1, 20, 19]))
	var boss := _state.combatants[1]
	var other := _state.combatants[2]
	var mace := boss.definition.weapon_by_id(&"mace")
	var fighter := _state.party()[0]
	assert_array(AdvantageResolver.for_attack(_state, boss, fighter, mace).advantages).is_empty()
	other.cell = Vector2i(2, 3)
	assert_array(AdvantageResolver.for_attack(_state, boss, fighter, mace).advantages).contains_exactly(
		[AdvantageResolver.PACK_TACTICS]
	)
	HitPoints.apply_damage(_state, other, 99, DamageType.Type.SLASHING)
	assert_array(AdvantageResolver.for_attack(_state, boss, fighter, mace).advantages).is_empty()


func test_a_ganger_hits_with_its_club_at_plus_two() -> void:
	var gangers := _press([Vector2i(3, 2)])
	assert_int(gangers[0].attack_bonus(_club(gangers[0]))).is_equal(2)
