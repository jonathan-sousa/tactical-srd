## Milos (bloc du Cultist Fanatic, SRD 5.2.1) : sa Lame du pacte (« Hit: 6
## (1d8 + 2) Slashing damage plus 7 (2d6) Necrotic damage »), et
## Immobilisation de personne une fois par jour (« Choose a Humanoid that
## you can see within range. The target must succeed on a Wisdom saving
## throw or have the Paralyzed condition for the duration. At the end of
## each of its turns, the target repeats the save, ending the spell on
## itself on a success. »), Concentration, une minute.
##
## Condition Paralyzed : « Incapacitated. Speed 0. You automatically fail
## Strength and Dexterity saving throws. Attack rolls against you have
## Advantage. Any attack roll that hits you is a Critical Hit if the
## attacker is within 5 feet of you. »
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


func _hold_person() -> SpellDef:
	return _milos.definition.spells[0]


## Milos lance Immobilisation de personne sur le Guerrier, qui fait `roll` à
## sa sauvegarde.
func _hold(roll: int) -> Array[CombatEvent]:
	return _run(CastSpellAction.new(_milos, _hold_person(), [_fighter]), [roll])


func test_milos_follows_the_cultist_fanatic_block() -> void:
	assert_int(ArmorClass.of(_state, _milos)).is_equal(13)
	assert_int(_milos.hp).is_equal(44)
	assert_int(AreaSpells.save_dc(_state, _milos)).is_equal(12)
	assert_int(_milos.attack_bonus(_milos.definition.weapons[0])).is_equal(4)
	# Pas d'emplacement : le sort, une fois par jour.
	assert_int(_milos.uses_left(Feature.SPELLCASTING)).is_equal(0)
	assert_int(_milos.uses_left(&"hold_person_per_day")).is_equal(1)


func test_a_failed_save_paralyzes_the_target() -> void:
	var events := _hold(2)
	assert_bool(_has_event(events, SaveSpellCastEvent)).is_true()
	assert_bool(_fighter.paralyzed).is_true()
	assert_bool(Effects.has_effect_from(_state, _fighter, Effect.PARALYZED, _milos)).is_true()
	assert_bool(Effects.has_effect(_state, _milos, Effect.CONCENTRATING)).is_true()
	# Une fois par jour : c'est fini.
	assert_int(_milos.uses_left(&"hold_person_per_day")).is_equal(0)
	assert_str(CastSpellAction.cast_reason(_state, _milos, _hold_person())).is_equal(Action.NO_USES_LEFT)


func test_a_successful_save_changes_nothing() -> void:
	_hold(19)
	assert_bool(_fighter.paralyzed).is_false()
	assert_bool(Effects.has_effect(_state, _fighter, Effect.PARALYZED)).is_false()


func test_hold_person_only_targets_a_humanoid() -> void:
	_fighter.definition.creature_type = &"monstrosity"
	var cast := CastSpellAction.new(_milos, _hold_person(), [_fighter])
	assert_str(cast.validate(_state)).is_equal(Action.TARGET_WRONG_TYPE)


## Neutralisé, vitesse 0, échec automatique en Force et en Dextérité,
## avantage aux attaques contre lui, critique au contact seulement.
func test_the_paralyzed_condition() -> void:
	_hold(2)
	assert_bool(Conditions.is_incapacitated(_state, _fighter)).is_true()
	assert_int(Movement.speed_in_squares(_state, _fighter)).is_equal(0)
	assert_bool(SavingThrows.auto_fails(_fighter, Abilities.Ability.DEXTERITY)).is_true()
	assert_bool(SavingThrows.auto_fails(_fighter, Abilities.Ability.STRENGTH)).is_true()
	assert_bool(SavingThrows.auto_fails(_fighter, Abilities.Ability.WISDOM)).is_false()
	var weapon := _milos.definition.weapons[0]
	var advantage := AdvantageResolver.for_attack(_state, _milos, _fighter, weapon)
	assert_array(advantage.advantages).contains([AdvantageResolver.TARGET_PARALYZED])
	assert_bool(AttackSequence.is_automatic_critical(_milos, _fighter)).is_true()
	assert_bool(AttackSequence.is_automatic_critical(_rogue, _fighter)).is_false()
	# Il n'est pas hors de combat pour autant.
	assert_bool(_fighter.is_down()).is_false()


## À la fin de chacun de ses tours, il refait sa sauvegarde ; réussie, il
## n'est plus paralysé.
func test_the_target_repeats_the_save_at_the_end_of_its_turns() -> void:
	_hold(2)
	_end_turns_until(_fighter)
	_run(EndTurnAction.new(_fighter), [2])
	assert_bool(_fighter.paralyzed).is_true()
	_end_turns_until(_fighter)
	var events := _run(EndTurnAction.new(_fighter), [19])
	assert_bool(_fighter.paralyzed).is_false()
	var ended := _events_of(events, EffectEndedEvent)
	assert_int(ended.size()).is_equal(1)
	assert_str((ended[0] as EffectEndedEvent).effect_id).is_equal(Effect.PARALYZED)


## Milos mort, sa Concentration cesse, et la paralysie avec elle.
func test_the_paralysis_ends_with_the_concentration() -> void:
	_hold(2)
	HitPoints.apply_damage(_state, _milos, 99, DamageType.Type.SLASHING)
	assert_bool(_fighter.paralyzed).is_false()
	assert_bool(Effects.has_effect(_state, _fighter, Effect.PARALYZED)).is_false()


## La Lame du pacte : 1d8 + 2, plus 2d6 (comptés tranchants).
func test_the_pact_blade_adds_two_d6() -> void:
	var events := _run(AttackAction.new(_milos, _fighter, _milos.definition.weapons[0]), [17, 4, 3, 5])
	var result := (_events_of(events, AttackRolledEvent)[0] as AttackRolledEvent).result
	assert_bool(result.hit).is_true()
	assert_int(result.damage).is_equal(4 + 2 + 3 + 5)


## Paralysé, au contact : avantage, et la touche est un critique (dés
## doublés, ceux de la Lame du pacte compris).
func test_a_paralyzed_target_is_hit_critically_in_melee() -> void:
	_hold(2)
	_end_turns_until(_fighter)
	_run(EndTurnAction.new(_fighter), [2])
	_end_turns_until(_milos)
	var blade := _milos.definition.weapons[0]
	var events := _run(AttackAction.new(_milos, _fighter, blade), [3, 12, 1, 1, 1, 1, 1, 1])
	var result := (_events_of(events, AttackRolledEvent)[0] as AttackRolledEvent).result
	assert_bool(result.critical).is_true()
	assert_int(result.damage).is_equal(6 + 2)


## L'IA : Milos immobilise d'abord, puis frappe de sa lame.
func test_milos_holds_a_person_then_strikes() -> void:
	var first := EnemyAI.next_action(_state, _milos)
	assert_object(first).is_instanceof(CastSpellAction)
	assert_object((first as CastSpellAction).spell).is_same(_hold_person())
	_run(first, [2])
	var second := EnemyAI.next_action(_state, _milos)
	assert_object(second).is_not_instanceof(CastSpellAction)
