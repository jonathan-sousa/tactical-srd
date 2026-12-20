## Les Boucliers jaunes (Mort à Freeport, partie II) tiennent jusqu'à la
## chute de leur chef, puis ceux qui tiennent encore debout s'enfuient
## (`EncounterDef.leader`). Décision de MJ : le SRD laisse le moral au MJ.
extends "res://tests/helpers/rules_suite.gd"


## Le Guerrier en (2, 2), le Roublard en (2, 4) ; un racoleur par case de
## `cells`, le dernier étant le chef (fiche du Chef des racoleurs) quand
## `with_leader` est vrai.
func _band(cells: Array[Vector2i], with_leader: bool = true) -> Array[Combatant]:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 4)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, cells, [], Fixtures.press_ganger())
	var boss := Fixtures.press_boss()
	encounter.enemies[-1].character = boss
	if with_leader:
		encounter.leader = boss
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	var definitions: Array[CharacterDef] = [Fixtures.fighter_lvl1(), rogue]
	_state = CombatState.create_party(encounter, definitions)
	var initiative: Array = [3, 2]
	for i in cells.size():
		initiative.append(20 - i)
	_state.start(_dice(initiative))
	var band: Array[Combatant] = []
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			band.append(combatant)
	return band


func test_the_band_flees_when_its_leader_falls() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(8, 4), Vector2i(10, 3)]
	var band := _band(cells)
	HitPoints.apply_damage(_state, band[0], 99, DamageType.Type.SLASHING)
	HitPoints.apply_damage(_state, band[1], 99, DamageType.Type.SLASHING)
	assert_bool(_state.over).is_false()
	var events := HitPoints.apply_damage(_state, band[3], 99, DamageType.Type.SLASHING)
	var fled := _events_of(events, EnemiesFledEvent)
	assert_int(fled.size()).is_equal(1)
	assert_array((fled[0] as EnemiesFledEvent).combatants).contains_exactly([band[2]])
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


## Le chef assommé compte comme tombé.
func test_a_knocked_out_leader_also_routs_the_band() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(10, 3)]
	var band := _band(cells)
	var events := HitPoints.apply_damage(_state, band[2], 99, DamageType.Type.BLUDGEONING, false, false, true)
	assert_bool(_has_event(events, EnemiesFledEvent)).is_true()
	assert_bool(_state.over).is_true()


func test_without_a_leader_the_band_fights_on() -> void:
	var cells: Array[Vector2i] = [Vector2i(8, 0), Vector2i(8, 2), Vector2i(10, 3)]
	var band := _band(cells, false)
	var events := HitPoints.apply_damage(_state, band[2], 99, DamageType.Type.SLASHING)
	assert_bool(_has_event(events, EnemiesFledEvent)).is_false()
	assert_bool(_state.combatants.has(band[0])).is_true()
	assert_bool(_state.over).is_false()
