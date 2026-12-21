## Injonction (SRD 5.2.1 « Command »), que Milos lance deux fois par jour
## (bloc du Cultist Fanatic : « 2/Day: Command ») : « The target must
## succeed on a Wisdom saving throw or follow the command on its next
## turn. » Seul l'ordre « Grovel » est joué : « The target has the Prone
## condition and then ends its turn. »
##
## Le Guerrier en (2, 2), au contact de Milos en (3, 2) ; le Roublard loin,
## en (2, 6). Milos joue le premier.
extends "res://tests/helpers/rules_suite.gd"

const FreeportFixtures := preload("res://tests/helpers/freeport_fixtures.gd")

var _fighter: Combatant
var _rogue: Combatant
var _milos: Combatant


func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 6)]
	var enemy_cells: Array[Vector2i] = [Vector2i(3, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, enemy_cells, [], FreeportFixtures.milos())
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	var party: Array[CharacterDef] = [Fixtures.fighter_lvl1(), rogue]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([2, 2, 20]))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	_milos = _state.combatants[2]
	assert_object(_state.active()).is_same(_milos)


func _command_spell() -> SpellDef:
	return _milos.definition.spells[1]


## Milos lance Injonction sur `target`, qui fait `roll` à sa sauvegarde.
func _command(target: Combatant, roll: int) -> Array[CombatEvent]:
	return _run(CastSpellAction.new(_milos, _command_spell(), [target]), [roll])


## Finit les tours jusqu'à celui de Milos. Le Guerrier, s'il est paralysé,
## refait sa sauvegarde à la fin de son tour : `fighter_rolls`.
func _end_turns_until_milos(fighter_rolls: Array = []) -> Array[CombatEvent]:
	var events := _run(EndTurnAction.new(_state.active()))
	while _state.active() != _milos:
		var rolls: Array = fighter_rolls if _state.active() == _fighter else []
		events.append_array(_run(EndTurnAction.new(_state.active()), rolls))
	return events


## Sauvegarde ratée : l'ordre attend son prochain tour. Une utilisation sur
## deux, sans emplacement ni Concentration (sort instantané).
func test_a_failed_save_commands_the_target() -> void:
	var events := _command(_fighter, 2)
	assert_bool(Effects.has_effect_from(_state, _fighter, Effect.COMMANDED, _milos)).is_true()
	assert_bool(_has_event(events, EffectAppliedEvent)).is_true()
	assert_bool(Effects.has_effect(_state, _milos, Effect.CONCENTRATING)).is_false()
	assert_int(_milos.uses_left(&"command_per_day")).is_equal(1)


func test_a_successful_save_resists_the_command() -> void:
	_command(_fighter, 20)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.COMMANDED)).is_false()


## Deux fois par jour, pas trois.
func test_command_is_cast_twice_a_day() -> void:
	_command(_fighter, 20)
	_state.action_used = false
	_command(_rogue, 20)
	assert_int(_milos.uses_left(&"command_per_day")).is_equal(0)
	assert_str(CastSpellAction.cast_reason(_state, _milos, _command_spell())).is_equal(Action.NO_USES_LEFT)


## À son tour, la cible se jette à plat ventre et son tour finit aussitôt :
## le tour suivant commence sans qu'elle ait rien fait.
func test_the_commanded_target_grovels_and_its_turn_ends() -> void:
	_command(_rogue, 2)
	_run(EndTurnAction.new(_milos))
	while _state.active() != _rogue and _state.active() != _milos:
		_run(EndTurnAction.new(_state.active()))
	assert_object(_state.active()).is_not_same(_rogue)
	assert_bool(Effects.has_effect(_state, _rogue, Effect.PRONE)).is_true()
	assert_bool(Effects.has_effect(_state, _rogue, Effect.COMMANDED)).is_false()


## Les événements : le tour de la cible commence, elle obéit, tombe à terre,
## puis le tour suivant commence.
func test_obeying_reports_the_command_then_the_next_turn() -> void:
	_command(_rogue, 2)
	var events := _end_turns_until_milos()
	var obeyed := -1
	var next_turn := -1
	for i in events.size():
		var ended := events[i] as EffectEndedEvent
		if ended != null and ended.combatant == _rogue and ended.effect_id == Effect.COMMANDED:
			obeyed = i
		var started := events[i] as TurnStartedEvent
		if started != null and obeyed >= 0 and next_turn < 0:
			next_turn = i
	assert_int(obeyed).is_greater_equal(0)
	assert_int(next_turn).is_greater(obeyed)


## Déjà à terre, la cible obéit sans tomber une seconde fois.
func test_a_prone_target_only_loses_its_turn() -> void:
	Effects.add_effect(_state, Effect.new(Effect.PRONE, _rogue, _rogue, Effect.Expiry.UNTIL_REMOVED))
	_command(_rogue, 2)
	var events := _end_turns_until_milos()
	var applied := _events_of(events, EffectAppliedEvent)
	(
		assert_bool(applied.any(func(e: CombatEvent) -> bool: return (e as EffectAppliedEvent).combatant == _rogue))
		. is_false()
	)
	assert_bool(Effects.has_effect(_state, _rogue, Effect.COMMANDED)).is_false()


## Tombée à 0 PV avant son tour, la cible ne peut plus obéir : l'ordre se
## perd, et son tour (le jet contre la mort) a lieu.
func test_a_downed_target_cannot_obey() -> void:
	_command(_fighter, 2)
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	# Le tour qui mène au sien lance son jet contre la mort : un dé de plus.
	while _state.active() != _fighter:
		EndTurnAction.new(_state.active()).execute(_state, _dice([10]))
	assert_object(_state.active()).is_same(_fighter)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.COMMANDED)).is_false()


## L'IA : Milos immobilise le Guerrier, puis, le tour suivant, ordonne au
## Roublard de se jeter à terre (le Guerrier paralysé ne compte plus).
func test_milos_holds_then_commands() -> void:
	var first := EnemyAI.next_action(_state, _milos) as CastSpellAction
	assert_object(first).is_not_null()
	assert_object(first.spell).is_same(_milos.definition.spells[0])
	assert_object(first.targets[0]).is_same(_fighter)
	_run(first, [2])
	_end_turns_until_milos([2])
	var second := EnemyAI.next_action(_state, _milos) as CastSpellAction
	assert_object(second).is_not_null()
	assert_object(second.spell).is_same(_command_spell())
	assert_object(second.targets[0]).is_same(_rogue)
