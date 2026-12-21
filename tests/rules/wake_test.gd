## Réveiller (Sommeil, SRD « Sleep ») : « The spell ends on a target if […]
## someone within 5 feet of it takes an action to shake it out of the
## spell's effect. » Malevir (niveau 2) en (1, 3) joue d'abord, puis le
## Guerrier en (5, 2), puis deux gobelins : la sphère de Sommeil centrée sur
## l'intersection (6, 3) prend ceux qui sont en (5, 3) et (6, 3).
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _malevir: Combatant
var _fighter: Combatant
var _goblins: Array[Combatant] = []


func before_test() -> void:
	_fight([Vector2i(5, 3), Vector2i(6, 3)])


func _fight(goblin_cells: Array[Vector2i]) -> void:
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [LevelTwo.malevir_lvl2(), fighter]
	var starts: Array[Vector2i] = [Vector2i(1, 3), Vector2i(5, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells)
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls := [20, 10]
	for i in goblin_cells.size():
		rolls.append(5 - i)
	_state.start(_dice(rolls))
	_malevir = _state.combatants[0]
	_fighter = _state.combatants[1]
	_goblins.clear()
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			_goblins.append(combatant)


## Malevir lance Sommeil ; `rolls` : les sauvegardes des gobelins pris.
func _sleep(rolls: Array) -> void:
	var spell: SpellDef = null
	for known in CastSpellAction.spells_of(_malevir):
		if known.id == &"sleep":
			spell = known
	_run(CastSpellAction.centered_on(_malevir, spell, Vector2i(6, 3)), rolls)


## Le premier gobelin rate ses deux sauvegardes et s'endort ; le second
## réussit la sienne. C'est ensuite le tour du second.
func _one_asleep() -> void:
	_sleep([1, 20])
	_end_turns_until(_goblins[0])
	_run(EndTurnAction.new(_goblins[0]), [1])
	assert_bool(_goblins[0].asleep).is_true()
	assert_object(_state.active()).is_same(_goblins[1])


func test_an_adjacent_creature_shakes_a_sleeper_awake() -> void:
	_one_asleep()
	var events := _run(WakeAction.new(_goblins[1], _goblins[0]))
	assert_object(events[0]).is_instanceof(CombatantWokenEvent)
	assert_object((events[0] as CombatantWokenEvent).waker).is_same(_goblins[1])
	assert_object(events[1]).is_instanceof(EffectEndedEvent)
	assert_str((events[1] as EffectEndedEvent).effect_id).is_equal(Effect.ASLEEP)
	assert_bool(_goblins[0].asleep).is_false()
	assert_bool(Effects.has_effect(_state, _goblins[0], Effect.PRONE)).is_true()
	assert_bool(_state.action_used).is_true()


## « Someone » : n'importe qui, même un ennemi du dormeur ; et l'engourdi
## aussi sort du sort.
func test_anyone_can_shake_a_drowsy_creature() -> void:
	_sleep([1, 20])
	_end_turns_until(_fighter)
	_run(WakeAction.new(_fighter, _goblins[0]))
	assert_bool(Effects.has_effect(_state, _goblins[0], Effect.DROWSY)).is_false()


func test_waking_needs_contact_and_a_creature_under_the_spell() -> void:
	_one_asleep()
	var goblin := _goblins[1]
	assert_str(WakeAction.new(goblin, _fighter).validate(_state)).is_equal(Action.NO_TARGET)
	assert_str(WakeAction.new(goblin, goblin).validate(_state)).is_equal(Action.NO_TARGET)
	goblin.cell = Vector2i(8, 3)
	assert_str(WakeAction.new(goblin, _goblins[0]).validate(_state)).is_equal(Action.TARGET_OUT_OF_REACH)


## Engourdi, on n'a pas d'action : on ne secoue personne.
func test_a_drowsy_creature_cannot_wake_another() -> void:
	_sleep([1, 1])
	_end_turns_until(_goblins[0])
	assert_str(WakeAction.new(_goblins[0], _goblins[1]).validate(_state)).is_equal(Action.INCAPACITATED)


func test_the_ai_wakes_an_adjacent_sleeping_ally() -> void:
	_one_asleep()
	var action := EnemyAI.next_action(_state, _goblins[1])
	assert_object(action).is_instanceof(WakeAction)
	assert_object((action as WakeAction).target).is_same(_goblins[0])


## Hors de portée d'un ennemi, il va au contact du dormeur.
func test_the_ai_walks_to_a_sleeping_ally() -> void:
	_fight([Vector2i(5, 3), Vector2i(10, 6)])
	_sleep([1])
	_end_turns_until(_goblins[0])
	_run(EndTurnAction.new(_goblins[0]), [1])
	var action := EnemyAI.next_action(_state, _goblins[1])
	assert_object(action).is_instanceof(MoveAction)
	assert_int(GridPathfinder.chebyshev((action as MoveAction).destination, _goblins[0].cell)).is_equal(1)


func test_the_record_keeps_the_sleeper() -> void:
	_one_asleep()
	var entry := WakeAction.new(_goblins[1], _goblins[0]).to_dict()
	assert_dict(entry).is_equal({"type": WakeAction.RECORD, "cell": [5, 3]})
	var read := CombatRecord.action_from_dict(_state, _goblins[1], entry)
	assert_object(read).is_instanceof(WakeAction)
	assert_object((read as WakeAction).target).is_same(_goblins[0])
