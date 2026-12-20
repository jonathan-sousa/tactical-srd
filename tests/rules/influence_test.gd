## Action Influencer (SRD « Influence ») : pousser un gobelin à fuir
## (Intimidation) ou à se rendre (Persuasion). Décisions de MJ : il hésite
## (test) seulement s'il est en sang ou le dernier de son camp debout, sinon
## il refuse (l'action n'est pas prise) ; DD 15 ou son Intelligence, la plus
## haute ; désavantage, car il est hostile ; réussi, il quitte le combat ;
## raté, on ne réessaie pas de la même façon sur lui pendant ce combat.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant


## Roublard (joue en premier) et Guerrier contre des gobelins (10 PV).
func _fight(goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = []) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 2), Vector2i(0, 0)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked)
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls: Array = [2, 20]
	for cell in goblin_cells:
		rolls.append(2)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.active()).is_same(_rogue)


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[2 + index]


func _influenced(events: Array[CombatEvent]) -> InfluenceAttemptedEvent:
	for event in events:
		if event is InfluenceAttemptedEvent:
			return event
	return null


func test_an_unhurt_goblin_with_friends_refuses_without_a_roll() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var influence := InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION)
	assert_str(influence.validate(_state)).is_equal(Action.UNWILLING)
	assert_bool(_state.action_used).is_false()


func test_a_bloodied_goblin_hesitates() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_goblin().hp = 5
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION).validate(_state)).is_empty()
	_goblin().hp = 6
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION).validate(_state)).is_equal(
		Action.UNWILLING
	)


func test_the_last_goblin_standing_hesitates() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_goblin(1).hp = 0
	_goblin(1).dead = true
	assert_str(InfluenceAction.new(_rogue, _goblin(0), CharacterDef.INTIMIDATION).validate(_state)).is_empty()


func test_success_with_disadvantage_makes_it_leave_the_fight() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var goblin := _goblin()
	goblin.hp = 4
	# Désavantage : 18 et 14, on garde 14 ; Persuasion + 2 = 16 contre DD 15.
	var events := _run(InfluenceAction.new(_rogue, goblin, CharacterDef.PERSUASION), [18, 14])
	var influenced := _influenced(events)
	assert_object(influenced).is_not_null()
	assert_int(influenced.total()).is_equal(16)
	assert_int(influenced.dc).is_equal(15)
	assert_bool(influenced.success).is_true()
	assert_bool(_state.action_used).is_true()
	assert_bool(_state.combatants.has(goblin)).is_false()
	assert_bool(_state.combatant_at(Vector2i(6, 2)) == null).is_true()
	assert_bool(_state.over).is_false()


## Test de caractéristique : « If the total equals or exceeds the DC, the
## ability check succeeds. »
func test_a_total_equal_to_the_dc_succeeds() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var goblin := _goblin()
	goblin.hp = 4
	# Désavantage : 18 et 13, on garde 13 ; Persuasion + 2 = 15 contre DD 15.
	var events := _run(InfluenceAction.new(_rogue, goblin, CharacterDef.PERSUASION), [18, 13])
	var influenced := _influenced(events)
	assert_int(influenced.total()).is_equal(15)
	assert_int(influenced.dc).is_equal(15)
	assert_bool(influenced.success).is_true()
	assert_bool(_state.combatants.has(goblin)).is_false()


func test_a_failure_forbids_the_same_way_but_not_the_other() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_goblin().hp = 4
	var events := _run(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION), [18, 3])
	assert_bool(_influenced(events).success).is_false()
	assert_bool(_state.combatants.has(_goblin())).is_true()
	_state.action_used = false
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION).validate(_state)).is_equal(
		Action.ALREADY_TRIED
	)
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.INTIMIDATION).validate(_state)).is_empty()
	# Personne ne peut reprendre la même façon : c'est le gobelin qui retient.
	assert_bool(InfluenceAction.has_tried(_state, _goblin(), CharacterDef.PERSUASION)).is_true()


func test_the_last_one_leaving_ends_the_fight() -> void:
	_fight([Vector2i(6, 2)])
	# Le dernier debout hésite : Persuasion 14 + 2 = 16 contre DD 15.
	var events := _run(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION), [18, 14])
	assert_bool(_influenced(events).success).is_true()
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


func test_turn_order_skips_a_goblin_that_left() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var leaving := _goblin(0)
	var staying := _goblin(1)
	leaving.hp = 4
	_run(InfluenceAction.new(_rogue, leaving, CharacterDef.PERSUASION), [18, 14])
	# Initiative : Roublard 25, gobelins 4 et 4, Guerrier 3. Le premier
	# gobelin est parti : après le Roublard, le second, puis le Guerrier.
	_run(EndTurnAction.new(_rogue))
	assert_object(_state.active()).is_same(staying)
	_run(EndTurnAction.new(staying))
	assert_object(_state.active()).is_same(_fighter)
	_run(EndTurnAction.new(_fighter))
	assert_object(_state.active()).is_same(_rogue)


## Influencer préparé, contre le gobelin dont c'est le tour : il quitte le
## combat en plein déplacement, son tour s'arrête là et le suivant commence
## (avant la 1.8.2, l'initiative se décalait et le gobelin suivant perdait
## son tour).
func test_a_goblin_influenced_during_its_own_turn_ends_it() -> void:
	_fight([Vector2i(6, 1), Vector2i(8, 4)])
	var leaving := _goblin(0)
	var staying := _goblin(1)
	leaving.hp = 4
	_run(ReadyAction.new(_rogue, InfluenceAction.ID, ReadyAction.ADJACENT))
	_run(EndTurnAction.new(_rogue))
	assert_object(_state.active()).is_same(leaving)
	_run(MoveAction.new(leaving, Vector2i(0, 1)))
	assert_object(_state.pending).is_instanceof(ReadyWindow)
	var influence := InfluenceAction.new(_rogue, leaving, CharacterDef.PERSUASION)
	influence.readied = true
	# Désavantage : 18 et 14, on garde 14 ; Persuasion + 2 = 16 contre DD 15.
	var events := _run(TriggerReadiedAction.new(_rogue, influence), [18, 14])
	assert_bool(_influenced(events).success).is_true()
	assert_bool(_state.combatants.has(leaving)).is_false()
	assert_object(_state.pending).is_null()
	assert_array(_state.suspended_moves).is_empty()
	# Le tour passe au gobelin suivant, avec tout son déplacement.
	assert_object(_state.active()).is_same(staying)
	assert_int(_state.round).is_equal(1)
	assert_int(_state.movement_left).is_equal(Movement.speed_in_squares(_state, staying))
	var started := _events_of(events, TurnStartedEvent)
	assert_int(started.size()).is_equal(1)
	assert_object((started[0] as TurnStartedEvent).combatant).is_same(staying)
	_run(EndTurnAction.new(staying))
	assert_object(_state.active()).is_same(_fighter)
	_run(EndTurnAction.new(_fighter))
	assert_object(_state.active()).is_same(_rogue)
	assert_int(_state.round).is_equal(2)


## Même chose quand le gobelin est le premier de l'initiative : le tour
## passe au deuxième, dans le même round.
func test_the_first_in_initiative_influenced_during_its_turn_passes_it_on() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 2), Vector2i(0, 0)]
	var goblin_cells: Array[Vector2i] = [Vector2i(6, 1), Vector2i(8, 4)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells)
	var party: Array[CharacterDef] = [Fixtures.fighter_lvl1(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	# Initiative : premier gobelin 20 + 2, Roublard 3 + 5, second gobelin
	# 2 + 2, Guerrier 2 + 1.
	_state.start(_dice([2, 3, 20, 2]))
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_state.pending.decider).execute(_state, _dice([]))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	var leaving := _goblin(0)
	leaving.hp = 4
	assert_object(_state.active()).is_same(leaving)
	_run(EndTurnAction.new(leaving))
	_run(ReadyAction.new(_rogue, InfluenceAction.ID, ReadyAction.ADJACENT))
	_end_turns_until(leaving)
	assert_int(_state.round).is_equal(2)
	_run(MoveAction.new(leaving, Vector2i(0, 1)))
	var influence := InfluenceAction.new(_rogue, leaving, CharacterDef.PERSUASION)
	influence.readied = true
	_run(TriggerReadiedAction.new(_rogue, influence), [18, 14])
	assert_bool(_state.combatants.has(leaving)).is_false()
	assert_object(_state.active()).is_same(_rogue)
	assert_int(_state.round).is_equal(2)


func test_a_goblin_leaving_earlier_in_the_order_takes_its_effects_along() -> void:
	# Le premier gobelin agrippe le Guerrier et il est à terre.
	_fight([Vector2i(1, 2), Vector2i(8, 4)])
	var leaving := _goblin(0)
	leaving.hp = 4
	Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, _fighter, leaving, Effect.Expiry.UNTIL_REMOVED))
	Effects.add_effect(_state, Effect.new(Effect.PRONE, leaving, leaving, Effect.Expiry.UNTIL_REMOVED))
	while _state.active() != _fighter:
		_run(EndTurnAction.new(_state.active()))
	# Le Guerrier, dernier de l'initiative, le persuade : 14 + 2 = 16 contre 15.
	_run(InfluenceAction.new(_fighter, leaving, CharacterDef.PERSUASION), [18, 14])
	assert_bool(_state.combatants.has(leaving)).is_false()
	assert_bool(Grappling.is_grappled(_state, _fighter)).is_false()
	for effect in _state.effects:
		assert_bool(effect.source == leaving or effect.target == leaving).is_false()
	# Le tour reste au Guerrier, et passe ensuite au Roublard.
	assert_object(_state.active()).is_same(_fighter)
	_run(EndTurnAction.new(_fighter))
	assert_object(_state.active()).is_same(_rogue)


func test_only_intimidation_or_persuasion_on_an_enemy_in_sight() -> void:
	var wall: Array[Vector2i] = [
		Vector2i(3, 0),
		Vector2i(3, 1),
		Vector2i(3, 2),
		Vector2i(3, 3),
		Vector2i(3, 4),
		Vector2i(3, 5),
		Vector2i(3, 6),
		Vector2i(3, 7)
	]
	_fight([Vector2i(6, 2)], wall)
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.INTIMIDATION).validate(_state)).is_equal(
		Action.TARGET_NOT_VISIBLE
	)
	_fight([Vector2i(6, 2)])
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.STEALTH).validate(_state)).is_equal(
		Action.INVALID_CHOICE
	)
	assert_str(InfluenceAction.new(_rogue, _fighter, CharacterDef.PERSUASION).validate(_state)).is_equal(
		Action.TARGET_NOT_ENEMY
	)
	_goblin().hp = 0
	_goblin().knocked_out = true
	assert_str(InfluenceAction.new(_rogue, _goblin(), CharacterDef.PERSUASION).validate(_state)).is_equal(
		Action.NO_TARGET
	)


func test_dc_is_fifteen_or_the_intelligence_score() -> void:
	_fight([Vector2i(6, 2)])
	assert_int(InfluenceAction.dc_for(_goblin())).is_equal(15)
	_goblin().definition.intelligence = 17
	assert_int(InfluenceAction.dc_for(_goblin())).is_equal(17)


func test_influencing_is_recorded_and_read_back() -> void:
	_fight([Vector2i(6, 2)])
	var entry := InfluenceAction.new(_rogue, _goblin(), CharacterDef.INTIMIDATION).to_dict()
	var decoded := CombatRecord.action_from_dict(_state, _rogue, entry) as InfluenceAction
	assert_object(decoded).is_not_null()
	assert_object(decoded.target).is_same(_goblin())
	assert_str(decoded.skill).is_equal(CharacterDef.INTIMIDATION)


## Condition Charmé : son charmeur a l'avantage pour l'influencer, qui
## annule le désavantage d'une créature hostile.
func test_the_charmer_influences_without_disadvantage() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var goblin := _goblin()
	goblin.hp = 4
	Effects.add_effect(_state, Effect.new(Effect.CHARMED, goblin, _rogue, Effect.Expiry.START_OF_SOURCE_TURN))
	# Un seul d20 : 14 ; Persuasion + 2 = 16 contre DD 15.
	var influenced := _influenced(_run(InfluenceAction.new(_rogue, goblin, CharacterDef.PERSUASION), [14]))
	assert_int(influenced.roll.mode).is_equal(Dice.RollMode.NORMAL)
	assert_bool(influenced.success).is_true()
