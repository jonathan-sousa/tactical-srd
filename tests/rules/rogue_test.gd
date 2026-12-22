## Le Roublard halfelin : Attaque sournoise, Vex, Chance, Discrétion
## naturelle, Alert (échange d'initiative), combat à deux armes, flèches.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant


## Guerrier et Roublard contre des gobelins de base. Le Roublard joue en
## premier (20 à l'initiative, 1 pour les autres) ; il refuse l'échange
## d'initiative d'Alert.
func _fight(
	fighter_cell: Vector2i, rogue_cell: Vector2i, goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = []
) -> void:
	var starts: Array[Vector2i] = [fighter_cell, rogue_cell]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked)
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	var rolls: Array = [1, 20]
	for cell in goblin_cells:
		rolls.append(1)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	assert_object(_state.pending).is_instanceof(InitiativeSwapWindow)
	DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.active()).is_same(_rogue)


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[2 + index]


func _weapon(id: StringName) -> WeaponDef:
	for weapon in _rogue.definition.weapons:
		if weapon.id == id:
			return weapon
	return null


func _attack(target: Combatant, weapon_id: StringName, rolls: Array, off_hand: bool = false) -> AttackResult:
	var action := AttackAction.new(_rogue, target, _weapon(weapon_id))
	action.off_hand = off_hand
	assert_str(action.validate(_state)).is_empty()
	for event in action.execute(_state, _dice(rolls)):
		if event is AttackRolledEvent:
			return (event as AttackRolledEvent).result
	return null


# --- Attaque sournoise -----------------------------------------------------------------


func test_sneak_attack_when_an_ally_is_next_to_the_target() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	# 15 + 5 = 20 : touché. Épée courte 4 + 3, Attaque sournoise 5.
	var result := _attack(_goblin(), &"shortsword", [15, 4, 5])
	assert_object(_sneak_roll(result)).is_not_null()
	assert_int(_sneak_roll(result).total).is_equal(5)
	assert_int(result.damage).is_equal(12)


## « the attack uses a Finesse or a Ranged weapon » : l'arc court, qui n'est
## pas Finesse, y donne droit aussi.
func test_sneak_attack_with_a_ranged_weapon() -> void:
	_fight(Vector2i(4, 2), Vector2i(8, 3), [Vector2i(4, 3)])
	_rogue.held.assign([_weapon(&"shortbow")])
	# 20 ft, personne au contact du Roublard : 15 + 5 = 20, touché. Arc court
	# 4 + 3, Attaque sournoise 5 (le Guerrier est au contact du gobelin).
	var result := _attack(_goblin(), &"shortbow", [15, 4, 5])
	assert_bool(result.ranged).is_true()
	assert_object(_sneak_roll(result)).is_not_null()
	assert_int(result.damage).is_equal(12)


func test_no_sneak_attack_alone_without_advantage() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var result := _attack(_goblin(), &"shortsword", [15, 4])
	assert_object(_sneak_roll(result)).is_null()
	assert_int(result.damage).is_equal(7)


func test_sneak_attack_with_advantage_even_alone() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	Effects.add_effect(_state, Effect.new(Effect.PRONE, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED))
	# Cible à terre au contact : avantage, 3 et 15.
	var result := _attack(_goblin(), &"shortsword", [3, 15, 4, 5])
	assert_int(_sneak_roll(result).total).is_equal(5)


func test_disadvantage_cancels_the_ally_condition() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	Effects.add_effect(_state, Effect.new(Effect.SAPPED, _rogue, _goblin(), Effect.Expiry.START_OF_SOURCE_TURN))
	var result := _attack(_goblin(), &"shortsword", [15, 18, 4])
	assert_object(_sneak_roll(result)).is_null()


func test_a_downed_ally_does_not_count() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	_fighter.hp = 0
	var result := _attack(_goblin(), &"shortsword", [15, 4])
	assert_object(_sneak_roll(result)).is_null()


func test_sneak_attack_once_per_turn() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortsword", [15, 4, 5])
	# Vex : la deuxième attaque a l'avantage (15 et 15), mais l'Attaque
	# sournoise est déjà prise ce tour-ci.
	var off_hand := _attack(_goblin(), &"dagger", [15, 15, 2], true)
	assert_object(_sneak_roll(off_hand)).is_null()


func test_critical_doubles_the_sneak_attack_dice() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	var result := _attack(_goblin(), &"shortsword", [20, 1, 2, 3, 4])
	assert_int(_sneak_roll(result).rolls.size()).is_equal(2)
	# 1 + 2 + 3 (Dex) + 3 + 4.
	assert_int(result.damage).is_equal(13)


func test_the_estimate_counts_sneak_attack() -> void:
	_fight(Vector2i(4, 2), Vector2i(4, 4), [Vector2i(4, 3)])
	var estimate := AttackEstimate.of(_state, _rogue, _goblin(), _weapon(&"shortsword"))
	assert_array(estimate.extra_damage).contains_exactly([_rogue.definition.feature(Feature.SNEAK_ATTACK)])
	assert_int(estimate.damage_min).is_equal(1 + 3 + 1)
	assert_int(estimate.damage_max).is_equal(6 + 3 + 6)


# --- Vex ---------------------------------------------------------------------------------


func test_vex_gives_advantage_on_the_next_attack_against_that_target() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortsword", [15, 4])
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.VEXED)).is_true()
	var advantage := AdvantageResolver.for_attack(_state, _rogue, _goblin(), _weapon(&"shortsword"))
	assert_int(advantage.mode).is_equal(Dice.RollMode.ADVANTAGE)
	assert_array(advantage.advantages).contains([AdvantageResolver.TARGET_VEXED])
	# Le Guerrier n'en profite pas.
	assert_int(AdvantageResolver.for_attack(_state, _fighter, _goblin(), _fighter.definition.weapons[0]).mode).is_equal(
		Dice.RollMode.NORMAL
	)


func test_vex_is_spent_by_the_next_attack() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortsword", [15, 4])
	_end_turns_until_next(_rogue)
	# Avantage : 2 et 3, raté ; l'avantage est dépensé, touché ou non.
	var result := _attack(_goblin(), &"shortsword", [2, 3])
	assert_int(result.roll.mode).is_equal(Dice.RollMode.ADVANTAGE)
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.VEXED)).is_false()


func test_vex_lasts_until_the_end_of_the_rogues_next_turn() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortsword", [15, 4])
	_end_turns_until_next(_rogue)
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.VEXED)).is_true()
	EndTurnAction.new(_rogue).execute(_state, _dice([]))
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.VEXED)).is_false()


## Vex vaut pour celui qui a frappé : deux attaquants qui gênent la même
## cible gardent chacun leur avantage (avant la 1.8.2, le second effaçait
## le premier).
func test_vex_from_two_attackers_is_kept_for_each() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var expiry := Effect.Expiry.END_OF_SOURCE_NEXT_TURN
	Effects.add_effect(_state, Effect.new(Effect.VEXED, _goblin(), _rogue, expiry))
	Effects.add_effect(_state, Effect.new(Effect.VEXED, _goblin(), _fighter, expiry))
	assert_bool(Effects.has_effect_from(_state, _goblin(), Effect.VEXED, _rogue)).is_true()
	assert_bool(Effects.has_effect_from(_state, _goblin(), Effect.VEXED, _fighter)).is_true()


func test_no_vex_without_damage() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_attack(_goblin(), &"shortsword", [5])
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.VEXED)).is_false()


# --- Chance halfeline --------------------------------------------------------------------


## Premier événement de ce type, ou `null`.
static func _first(events: Array[CombatEvent], script: Script) -> CombatEvent:
	for event in events:
		if event.get_script() == script:
			return event
	return null


func test_a_one_on_an_attack_asks_for_luck() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var events := AttackAction.new(_rogue, _goblin(), _weapon(&"shortsword")).execute(_state, _dice([1]))
	# L'attaque attend la décision : pas encore de jet d'attaque au journal.
	assert_object(_first(events, AttackRolledEvent)).is_null()
	assert_object(_state.pending).is_instanceof(LuckWindow)
	assert_object(_state.pending.decider).is_same(_rogue)
	var answered := UseLuckAction.new(_rogue).execute(_state, _dice([15, 4]))
	var result := (_first(answered, AttackRolledEvent) as AttackRolledEvent).result
	assert_int(result.roll.natural).is_equal(15)
	assert_int(result.roll.luck_rerolls).is_equal(1)
	assert_bool(result.hit).is_true()


func test_luck_opens_a_decision_on_a_one_only_once() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var test := D20Test.new(_rogue, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, 0, 15)
	test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	assert_object(Features.d20_decision(_state, test)).is_instanceof(LuckWindow)
	test.luck_used = true
	assert_object(Features.d20_decision(_state, test)).is_null()
	# Le Guerrier n'a pas cette chance.
	var fighter_test := D20Test.new(
		_fighter, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, Dice.RollMode.NORMAL, 0, 15
	)
	fighter_test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	assert_object(Features.d20_decision(_state, fighter_test)).is_null()


## Test du Roublard avec ce jet de deux d20.
func _two_dice_test(mode: Dice.RollMode, rolls: Array[int]) -> D20Test:
	var test := D20Test.new(_rogue, D20Test.Kind.ABILITY_CHECK, CharacterDef.PERCEPTION, mode, 0, 15)
	var kept := maxi(rolls[0], rolls[1]) if mode == Dice.RollMode.ADVANTAGE else mini(rolls[0], rolls[1])
	test.roll = D20Roll.new(mode, rolls, kept)
	return test


## « you can reroll the die » : la Chance n'est proposée que si relancer un
## 1 peut changer le résultat (avant la 1.8.2 : dès qu'un dé montrait 1).
func test_luck_is_offered_only_when_rerolling_a_one_can_change_the_result() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var cases: Array = [
		[Dice.RollMode.ADVANTAGE, [1, 18], false],
		[Dice.RollMode.ADVANTAGE, [1, 1], true],
		[Dice.RollMode.DISADVANTAGE, [1, 15], true],
		[Dice.RollMode.DISADVANTAGE, [1, 1], false],
	]
	for case: Array in cases:
		var rolls: Array[int] = []
		rolls.assign(case[1])
		var offered := Features.d20_decision(_state, _two_dice_test(case[0], rolls)) != null
		assert_bool(offered).override_failure_message("Chance sur %s" % [case[1]]).is_equal(case[2])


## Un seul dé relancé, même quand les deux montrent 1 (avant la 1.8.2 : les
## deux).
func test_luck_rerolls_a_single_die() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	var test := _two_dice_test(Dice.RollMode.ADVANTAGE, [1, 1] as Array[int])
	test.reroll_one(_dice([15]))
	assert_array(test.roll.rolls).contains_exactly([15, 1])
	assert_int(test.roll.natural).is_equal(15)
	assert_int(test.roll.luck_rerolls).is_equal(1)


func test_luck_must_keep_the_new_roll() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	AttackAction.new(_rogue, _goblin(), _weapon(&"shortsword")).execute(_state, _dice([1]))
	var answered := UseLuckAction.new(_rogue).execute(_state, _dice([1]))
	var result := (_first(answered, AttackRolledEvent) as AttackRolledEvent).result
	assert_int(result.roll.natural).is_equal(1)
	assert_bool(result.hit).is_false()
	# Un seul recours à la Chance par dé : pas de nouvelle question.
	assert_object(_state.pending).is_null()


func test_declining_luck_keeps_the_one() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	AttackAction.new(_rogue, _goblin(), _weapon(&"shortsword")).execute(_state, _dice([1]))
	var answered := DeclineLuckAction.new(_rogue).execute(_state, _dice([]))
	var result := (_first(answered, AttackRolledEvent) as AttackRolledEvent).result
	assert_int(result.roll.natural).is_equal(1)
	assert_int(result.roll.luck_rerolls).is_equal(0)


func test_luck_on_hide_and_death_saves_but_not_for_the_fighter() -> void:
	var wall: Array[Vector2i] = [Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5)]
	_fight(Vector2i(0, 7), Vector2i(4, 4), [Vector2i(8, 4)], wall)
	assert_array(Stealth.roll_hide(_state, _rogue, _dice([1]), null)).is_empty()
	var hide := _first(UseLuckAction.new(_rogue).execute(_state, _dice([10])), HideAttemptedEvent) as HideAttemptedEvent
	assert_int(hide.roll.natural).is_equal(10)
	assert_bool(hide.lucky).is_true()
	assert_array(HitPoints.roll_death_save(_state, _rogue, _dice([1]))).is_empty()
	var save := (
		_first(UseLuckAction.new(_rogue).execute(_state, _dice([12])), DeathSaveRolledEvent) as DeathSaveRolledEvent
	)
	assert_int(save.roll.natural).is_equal(12)
	assert_bool(save.lucky).is_true()
	# Le Guerrier n'est pas halfelin : pas de question sur un 1.
	var fighter_test := D20Test.new(_fighter, D20Test.Kind.ATTACK, D20Test.ATTACK, Dice.RollMode.NORMAL, 5, 15)
	fighter_test.roll = D20Roll.new(Dice.RollMode.NORMAL, [1], 1)
	assert_object(Features.d20_decision(_state, fighter_test)).is_null()


func test_luck_on_initiative_before_the_order_is_set() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(4, 4)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(8, 4)] as Array[Vector2i])
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	# Guerrier 10, Roublard 1 (Chance), Gobelin 5.
	var events := _state.start(_dice([10, 1, 5]))
	assert_object(_state.pending).is_instanceof(LuckWindow)
	assert_object(_state.active()).is_null()
	assert_object(_first(events, InitiativeRolledEvent)).is_null()
	events = UseLuckAction.new(_state.combatants[1]).execute(_state, _dice([19]))
	assert_object(_first(events, InitiativeRolledEvent)).is_not_null()
	assert_object(_state.initiative[0].combatant).is_same(_state.combatants[1])


func test_ai_always_uses_luck() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	AttackAction.new(_rogue, _goblin(), _weapon(&"shortsword")).execute(_state, _dice([1]))
	assert_object(EnemyAI.decide(_state)).is_instanceof(UseLuckAction)


# --- Discrétion naturelle ----------------------------------------------------------------


func test_rogue_can_hide_behind_a_larger_ally() -> void:
	# Le Guerrier (Moyen) est entre le gobelin et le Roublard (Petit).
	_fight(Vector2i(3, 3), Vector2i(1, 3), [Vector2i(6, 3)])
	assert_bool(Stealth.can_hide(_state, _rogue)).is_true()
	assert_str(HideAction.new(_rogue).validate(_state)).is_empty()


func test_a_larger_creature_on_the_line_conceals_the_rogue() -> void:
	_fight(Vector2i(3, 3), Vector2i(1, 3), [Vector2i(6, 3)])
	assert_bool(Features.conceals(_state, _rogue, _goblin(), _rogue.cell)).is_true()
	# Ailleurs, rien entre eux.
	assert_bool(Features.conceals(_state, _rogue, _goblin(), Vector2i(1, 0))).is_false()


func test_the_fighter_cannot_hide_behind_the_rogue() -> void:
	_fight(Vector2i(1, 3), Vector2i(3, 3), [Vector2i(6, 3)])
	assert_bool(Stealth.can_hide(_state, _fighter)).is_false()


func test_a_creature_of_the_same_size_does_not_hide_the_rogue() -> void:
	# Un gobelin inconscient (Petit, comme le halfelin) entre les deux ne
	# suffit pas.
	_fight(Vector2i(0, 7), Vector2i(1, 3), [Vector2i(6, 3), Vector2i(3, 3)])
	_goblin(1).hp = 0
	assert_bool(_goblin(1).dead).is_false()
	assert_bool(Stealth.can_hide(_state, _rogue)).is_false()


func test_hidden_behind_the_fighter_the_rogue_stays_unseen() -> void:
	_fight(Vector2i(3, 3), Vector2i(1, 3), [Vector2i(6, 3)])
	HideAction.new(_rogue).execute(_state, _dice([15]))
	assert_bool(Stealth.is_hidden(_state, _rogue)).is_true()
	EndTurnAction.new(_rogue).execute(_state, _dice([]))
	assert_bool(Stealth.is_hidden(_state, _rogue)).is_true()


# --- Alert ---------------------------------------------------------------------------------


func _alert_fight(rolls: Array) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1)]
	var goblins: Array[Vector2i] = [Vector2i(8, 4)]
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]


func test_alert_asks_to_swap_before_the_first_turn() -> void:
	# Guerrier 18 + 1, Roublard 2 + 5, gobelin 10 + 2.
	var events := _state_start_events([18, 2, 10])
	assert_object(_state.pending).is_instanceof(InitiativeSwapWindow)
	var window := _state.pending as InitiativeSwapWindow
	assert_object(window.decider).is_same(_rogue)
	assert_array(window.allies).contains_exactly([_fighter])
	for event in events:
		assert_bool(event is TurnStartedEvent).is_false()


func test_only_alert_opens_an_initiative_decision() -> void:
	_alert_fight([18, 2, 10])
	assert_object(Features.initiative_decision(_state, _rogue)).is_instanceof(InitiativeSwapWindow)
	assert_object(Features.initiative_decision(_state, _fighter)).is_null()
	_rogue.hp = 0
	assert_object(Features.initiative_decision(_state, _rogue)).is_null()


## Remarque de l'agent bêta-testeur (session Q2) : échanger deux totaux
## égaux ne change que l'ordre de l'égalité, que le joueur choisit déjà.
func test_no_swap_with_an_ally_at_the_same_total() -> void:
	# Guerrier 6 + 1, Roublard 2 + 5 : 7 partout.
	_alert_fight([6, 2, 10])
	assert_object(Features.initiative_decision(_state, _rogue)).is_null()


func test_swapping_exchanges_the_two_initiatives() -> void:
	_alert_fight([18, 2, 10])
	var events := SwapInitiativeAction.new(_rogue, _fighter).execute(_state, _dice([]))
	assert_object(_state.pending).is_null()
	assert_object(_state.initiative[0].combatant).is_same(_rogue)
	assert_int(_state.initiative[0].total()).is_equal(19)
	assert_object(_state.initiative[2].combatant).is_same(_fighter)
	assert_object(_state.active()).is_same(_rogue)
	assert_object(events.back()).is_instanceof(TurnStartedEvent)
	var swapped := _events_of(events, InitiativeSwappedEvent)
	assert_int(swapped.size()).is_equal(1)
	assert_object((swapped[0] as InitiativeSwappedEvent).combatant).is_same(_rogue)
	assert_object((swapped[0] as InitiativeSwappedEvent).ally).is_same(_fighter)


## Deux porteurs d'Alert : chacun reçoit sa question, dans l'ordre
## d'initiative, avant le premier tour (avant la 1.8.2, seul le premier).
func test_every_alert_holder_is_asked_in_turn() -> void:
	var second := Fixtures.rogue_lvl1()
	second.id = &"rogue_b"
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]
	var goblins: Array[Vector2i] = [Vector2i(8, 4)]
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1(), second]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	# Guerrier 2 + 1, Roublards 18 + 5 et 17 + 5, gobelin 10 + 2.
	_state.start(_dice([2, 18, 17, 10]))
	var first_rogue := _state.combatants[1]
	var second_rogue := _state.combatants[2]
	assert_object(_state.pending.decider).is_same(first_rogue)
	var events := DeclineSwapAction.new(first_rogue).execute(_state, _dice([]))
	assert_object(_state.pending).is_instanceof(InitiativeSwapWindow)
	assert_object(_state.pending.decider).is_same(second_rogue)
	assert_bool(_has_event(events, TurnStartedEvent)).is_false()
	events = DeclineSwapAction.new(second_rogue).execute(_state, _dice([]))
	assert_object(_state.pending).is_null()
	assert_object(events.back()).is_instanceof(TurnStartedEvent)
	assert_object(_state.active()).is_same(first_rogue)


func test_declining_keeps_the_order() -> void:
	_alert_fight([18, 2, 10])
	DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.pending).is_null()
	assert_object(_state.active()).is_same(_fighter)


func test_no_swap_with_an_incapacitated_ally() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1)]
	var goblins: Array[Vector2i] = [Vector2i(8, 4)]
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_state.combatants[0].hp = 0
	# Initiative : Guerrier 18, Roublard 2, gobelin 10.
	_state.start(_dice([18, 2, 10]))
	assert_object(_state.pending).is_null()


func test_ai_swaps_to_let_the_fighter_go_first() -> void:
	# Roublard 15 + 5 avant le Guerrier 2 + 1 : l'IA échange.
	_alert_fight([2, 15, 10])
	var answer := EnemyAI.decide(_state)
	assert_object(answer).is_instanceof(SwapInitiativeAction)
	_alert_fight([18, 2, 10])
	assert_object(EnemyAI.decide(_state)).is_instanceof(DeclineSwapAction)


func _state_start_events(rolls: Array) -> Array[CombatEvent]:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1)]
	var goblins: Array[Vector2i] = [Vector2i(8, 4)]
	var party: Array[CharacterDef] = [Fixtures.bare_fighter(), Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	return _state.start(_dice(rolls))


# --- Combat à deux armes -------------------------------------------------------------------


func test_off_hand_attack_after_a_light_weapon_without_the_modifier() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	# Dague d'abord (pas de maîtrise, donc pas de Vex), puis l'épée courte.
	_attack(_goblin(), &"dagger", [15, 4])
	var result := _attack(_goblin(), &"shortsword", [15, 3], true)
	assert_bool(result.off_hand).is_true()
	assert_int(result.damage).is_equal(3)
	assert_bool(_state.bonus_action_used).is_true()
	# La dague n'est pas lancée : elle reste.
	assert_int(_rogue.quantity(_weapon(&"dagger"))).is_equal(2)


func test_two_light_weapons_allow_an_off_hand_attack() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	# Épée courte et dagues : deux armes Légères. L'espadon du Guerrier n'en est pas une.
	assert_bool(AttackAction.has_off_hand_weapons(_rogue)).is_true()
	assert_bool(AttackAction.has_off_hand_weapons(_fighter)).is_false()


func test_off_hand_needs_an_attack_with_a_light_weapon_first() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	assert_bool(AttackAction.is_off_hand_open(_state)).is_false()
	var early := AttackAction.new(_rogue, _goblin(), _weapon(&"dagger"))
	early.off_hand = true
	assert_str(early.validate(_state)).is_equal(Action.NO_OFF_HAND_ATTACK)
	# L'arc court n'est pas une arme Légère.
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortbow", [5, 5])
	var after_bow := AttackAction.new(_rogue, _goblin(), _weapon(&"dagger"))
	after_bow.off_hand = true
	assert_str(after_bow.validate(_state)).is_equal(Action.NO_OFF_HAND_ATTACK)


func test_off_hand_must_use_a_different_light_weapon() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	_attack(_goblin(), &"shortsword", [5])
	assert_bool(AttackAction.is_off_hand_open(_state)).is_true()
	var same := AttackAction.new(_rogue, _goblin(), _weapon(&"shortsword"))
	same.off_hand = true
	assert_str(same.validate(_state)).is_equal(Action.OFF_HAND_WEAPON)


func test_two_daggers_make_two_different_weapons() -> void:
	_fight(Vector2i(0, 0), Vector2i(4, 4), [Vector2i(4, 3)])
	_goblin().definition.max_hp = 40
	_goblin().hp = 40
	# Une dague dans chaque main.
	_rogue.held.assign([_weapon(&"dagger"), _weapon(&"dagger")])
	_attack(_goblin(), &"dagger", [5])
	var second := AttackAction.new(_rogue, _goblin(), _weapon(&"dagger"))
	second.off_hand = true
	assert_str(second.validate(_state)).is_empty()
	# Avec une seule dague, ce serait la même arme.
	_rogue.quantities[&"dagger"] = 1
	_rogue.held.assign([_weapon(&"dagger")])
	assert_str(second.validate(_state)).is_equal(Action.OFF_HAND_WEAPON)


func test_monsters_use_their_stat_block_not_two_weapon_fighting() -> void:
	var minion_cells: Array[Vector2i] = [Vector2i(1, 0)]
	var encounter := Fixtures.encounter(Vector2i(12, 8), Vector2i(0, 0), minion_cells, [], Fixtures.goblin_minion())
	_state = Fixtures.solo_combat(encounter, Fixtures.bare_fighter())
	_state.start(_dice([1, 20]))
	var minion := _state.combatants[1]
	AttackAction.new(minion, _state.combatants[0], minion.definition.weapons[0]).execute(_state, _dice([5]))
	var second := AttackAction.new(minion, _state.combatants[0], minion.definition.weapons[0])
	second.off_hand = true
	assert_str(second.validate(_state)).is_equal(Action.NO_OFF_HAND_ATTACK)


# --- Flèches ---------------------------------------------------------------------------------


func test_each_shot_spends_an_arrow() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 4), [Vector2i(6, 4)])
	_attack(_goblin(), &"shortbow", [5])
	assert_int(_rogue.quantity(_weapon(&"shortbow"))).is_equal(19)


func test_half_the_spent_arrows_are_recovered_after_the_fight() -> void:
	var before := PartyMember.fresh(Fixtures.rogue_lvl1())
	assert_int(before.ammunition[&"shortbow"]).is_equal(20)
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	rogue.quantities[&"shortbow"] = 15
	var after := PartyMember.after_combat(before, rogue)
	# 5 tirées : 2 récupérées (arrondi vers le bas).
	assert_int(after.ammunition[&"shortbow"]).is_equal(17)
	# Les dagues ne sont pas des munitions : elles ne sont pas suivies.
	assert_bool(after.ammunition.has(&"dagger")).is_false()


func test_arrows_are_saved_and_restored() -> void:
	var member := PartyMember.fresh(Fixtures.rogue_lvl1())
	member.ammunition[&"shortbow"] = 12
	var read := PartyMember.from_dict(JSON.parse_string(JSON.stringify(member.to_dict())))
	assert_int(read.ammunition[&"shortbow"]).is_equal(12)
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	read.apply_to(rogue)
	assert_int(rogue.quantities[&"shortbow"]).is_equal(12)


func test_a_member_saved_without_arrows_has_a_full_quiver() -> void:
	var raw := {"def_id": "rogue_lvl1", "hp_current": 10, "resources": {}}
	var member := PartyMember.from_dict(raw)
	assert_object(member).is_not_null()
	member.clamp_to(Fixtures.rogue_lvl1())
	assert_int(member.ammunition[&"shortbow"]).is_equal(20)


## Un test peut finir sur une question laissée ouverte (state.pending) : on la
## lâche, sinon sa fonction de suite retiendrait l'état du combat.
func after_test() -> void:
	if _state != null:
		_state.release()


## Dés de l'Attaque sournoise d'une attaque du Roublard, ou `null`.
func _sneak_roll(result: AttackResult) -> DiceRoll:
	return result.extra_damage.get(_rogue.definition.feature(Feature.SNEAK_ATTACK)) as DiceRoll
