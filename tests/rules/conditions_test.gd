## Conditions Empoisonné, Charmé et Effrayé (SRD 5.2.1) : leurs effets, la
## touche qui les inflige contre un jet de sauvegarde, et l'avantage de la
## Résistance naine et de Fey Ancestry.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _goblin: Combatant


## Le Guerrier en (0, 0), le gobelin en (4, 0) ; le gobelin joue d'abord.
func before_test() -> void:
	_start(Vector2i(4, 0))


func _start(goblin_cell: Vector2i, blocked: Array[Vector2i] = []) -> void:
	# Sans Inspiration héroïque : un jet raté ne s'arrête pas sur sa question.
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	_state = Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 4), Vector2i(0, 0), [goblin_cell] as Array[Vector2i], blocked), fighter
	)
	_state.start(_dice([2, 20]))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]


func _afflict(target: Combatant, condition: StringName, source: Combatant) -> void:
	Effects.add_effect(_state, Effect.new(condition, target, source, Effect.Expiry.START_OF_SOURCE_TURN))


## Un test de caractéristique du Guerrier : le mode de son jet, une fois lancé.
func _check_mode(mode: Dice.RollMode) -> Dice.RollMode:
	var test := D20Test.new(_fighter, D20Test.Kind.ABILITY_CHECK, CharacterDef.ATHLETICS, mode, 0, 10)
	test.finish = func(_rolled: D20Test, _next_dice: Dice) -> Array[CombatEvent]: return []
	D20Tests.roll(_state, test, _dice([10, 10]))
	return test.mode


func test_poisoned_attacks_and_checks_have_disadvantage() -> void:
	_afflict(_fighter, Effect.POISONED, _goblin)
	var weapon := _fighter.melee_weapon()
	var result := AdvantageResolver.for_attack(_state, _fighter, _goblin, weapon)
	assert_array(result.disadvantages).contains([AdvantageResolver.ATTACKER_POISONED])
	assert_int(_check_mode(Dice.RollMode.NORMAL)).is_equal(Dice.RollMode.DISADVANTAGE)
	# Un avantage et ce désavantage s'annulent.
	assert_int(_check_mode(Dice.RollMode.ADVANTAGE)).is_equal(Dice.RollMode.NORMAL)


func test_frightened_only_while_the_source_is_in_sight() -> void:
	_afflict(_fighter, Effect.FRIGHTENED, _goblin)
	var weapon := _fighter.melee_weapon()
	var result := AdvantageResolver.for_attack(_state, _fighter, _goblin, weapon)
	assert_array(result.disadvantages).contains([AdvantageResolver.ATTACKER_FRIGHTENED])
	assert_int(_check_mode(Dice.RollMode.NORMAL)).is_equal(Dice.RollMode.DISADVANTAGE)
	# Derrière un mur, la source de sa peur hors de vue : plus de désavantage.
	var wall: Array[Vector2i] = [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
	_start(Vector2i(4, 0), wall)
	_afflict(_fighter, Effect.FRIGHTENED, _goblin)
	assert_bool(Conditions.sees_fear_source(_state, _fighter)).is_false()
	assert_int(_check_mode(Dice.RollMode.NORMAL)).is_equal(Dice.RollMode.NORMAL)


func test_frightened_never_moves_closer_to_the_source() -> void:
	_end_turns_until(_fighter)
	_afflict(_fighter, Effect.FRIGHTENED, _goblin)
	var reachable := Movement.reachable_cells(_state)
	# Le gobelin est à 4 cases : rien à 3 cases ou moins de lui.
	assert_bool(reachable.has(Vector2i(1, 0))).is_false()
	assert_bool(reachable.has(Vector2i(1, 3))).is_false()
	# Il peut rester à la même distance, ou s'éloigner.
	assert_bool(reachable.has(Vector2i(0, 3))).is_true()
	assert_str(MoveAction.new(_fighter, Vector2i(1, 0)).validate(_state)).is_not_empty()


func test_charmed_cannot_harm_the_charmer() -> void:
	_start(Vector2i(1, 0))
	_end_turns_until(_fighter)
	_afflict(_fighter, Effect.CHARMED, _goblin)
	var weapon := _fighter.melee_weapon()
	assert_str(AttackAction.new(_fighter, _goblin, weapon).validate(_state)).is_equal(Action.CHARMED_BY_TARGET)
	var grapple := UnarmedStrikeAction.new(_fighter, _goblin, UnarmedStrikeAction.Mode.GRAPPLE)
	assert_str(grapple.validate(_state)).is_equal(Action.CHARMED_BY_TARGET)
	assert_str(CastSpellAction.validate_target(_state, _fighter, Fixtures.fire_bolt(), _goblin)).is_equal(
		Action.CHARMED_BY_TARGET
	)


func test_charmed_makes_no_opportunity_attack_against_the_charmer() -> void:
	_start(Vector2i(1, 0))
	var reactor := OpportunityAttacks.opportunity_reactor(_state, _goblin, _goblin.cell, Vector2i(3, 0), [])
	assert_object(reactor).is_same(_fighter)
	_afflict(_fighter, Effect.CHARMED, _goblin)
	reactor = OpportunityAttacks.opportunity_reactor(_state, _goblin, _goblin.cell, Vector2i(3, 0), [])
	assert_object(reactor).is_null()


func test_a_charmed_monster_leaves_its_charmer_alone() -> void:
	_start(Vector2i(1, 0))
	_afflict(_goblin, Effect.CHARMED, _fighter)
	var action := EnemyAI.next_action(_state, _goblin)
	assert_bool(action is AttackAction).is_false()


## Une arme qui empoisonne : sauvegarde de Constitution DD 11.
func _venom() -> WeaponDef:
	var weapon := _goblin.weapon_by_id(&"scimitar")
	weapon.on_hit_condition = Effect.POISONED
	weapon.on_hit_save_ability = Abilities.Ability.CONSTITUTION
	weapon.on_hit_save_dc = 11
	return weapon


func test_a_hit_poisons_on_a_failed_save() -> void:
	_start(Vector2i(1, 0))
	# Touché (19), 1d6 : 3 ; sauvegarde de Constitution : 2 + 4, ratée.
	var events := _run(AttackAction.new(_goblin, _fighter, _venom()), [19, 3, 2])
	var saves := _events_of(events, SavingThrowRolledEvent)
	assert_int(saves.size()).is_equal(1)
	assert_str((saves[0] as SavingThrowRolledEvent).reason).is_equal(Effect.POISONED)
	assert_bool((saves[0] as SavingThrowRolledEvent).success).is_false()
	assert_bool(Effects.has_effect_from(_state, _fighter, Effect.POISONED, _goblin)).is_true()
	# Jusqu'au début du prochain tour du gobelin.
	_end_turns_until_next(_goblin)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.POISONED)).is_false()


func test_a_successful_save_avoids_the_condition() -> void:
	_start(Vector2i(1, 0))
	_run(AttackAction.new(_goblin, _fighter, _venom()), [19, 3, 15])
	assert_bool(Effects.has_effect(_state, _fighter, Effect.POISONED)).is_false()


func test_a_miss_inflicts_nothing() -> void:
	_start(Vector2i(1, 0))
	var events := _run(AttackAction.new(_goblin, _fighter, _venom()), [2])
	assert_bool(_has_event(events, SavingThrowRolledEvent)).is_false()


func test_dwarven_resilience_and_fey_ancestry_give_advantage() -> void:
	var thorgrim := Combatant.new(Fixtures.thorgrim_lvl1(), Combatant.Side.PLAYER)
	var malevir := Combatant.new(Fixtures.malevir_lvl1(), Combatant.Side.PLAYER)
	var constitution := Abilities.Ability.CONSTITUTION
	var wisdom := Abilities.Ability.WISDOM
	assert_int(SavingThrows.mode(_state, thorgrim, constitution, Effect.POISONED)).is_equal(Dice.RollMode.ADVANTAGE)
	assert_int(SavingThrows.mode(_state, thorgrim, constitution)).is_equal(Dice.RollMode.NORMAL)
	assert_int(SavingThrows.mode(_state, malevir, wisdom, Effect.CHARMED)).is_equal(Dice.RollMode.ADVANTAGE)
	assert_int(SavingThrows.mode(_state, malevir, wisdom, Effect.POISONED)).is_equal(Dice.RollMode.NORMAL)
