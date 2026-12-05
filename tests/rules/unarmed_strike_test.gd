## Frappe à mains nues (SRD 5.2.1 « Unarmed Strike ») et jets de
## sauvegarde : dégâts, Agripper (condition Agrippé, se libérer, lâcher
## prise, traîner), Pousser (repousser ou mettre à terre), et en attaque
## d'opportunité.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

const GRAPPLE := UnarmedStrikeAction.Mode.GRAPPLE
const SHOVE := UnarmedStrikeAction.Mode.SHOVE

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


## Guerrier complet en `fighter_cell`, Roublard en `rogue_cell`, gobelins
## guerriers complets (40 PV) aux cases données. Initiative : Guerrier,
## Roublard, puis les gobelins. Sans Savage Attacker ni Inspiration, sauf
## `keep_feats`.
func _fight(
	fighter_cell: Vector2i,
	rogue_cell: Vector2i,
	goblin_cells: Array[Vector2i],
	blocked: Array[Vector2i] = [],
	keep_feats: bool = false
) -> void:
	var starts: Array[Vector2i] = [fighter_cell, rogue_cell]
	var fighter := Fixtures.full_fighter()
	if not keep_feats:
		Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue()]
	_state = CombatState.create_party(
		Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked, Fixtures.full_goblin()), party
	)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	# Un 1 ouvrirait la Chance du Halfelin : le Roublard tire 2.
	var rolls: Array = [20, 2]
	for cell in goblin_cells:
		rolls.append(1)
	_state.start(_dice(rolls))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	for goblin in _goblins():
		goblin.definition.max_hp = 40
		goblin.hp = 40


func _goblins() -> Array[Combatant]:
	return _state.combatants.slice(2)


func _goblin() -> Combatant:
	return _goblins()[0]


func _weapon(who: Combatant, id: StringName) -> WeaponDef:
	return who.definition.weapon_by_id(id)


func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(_state)).is_empty()
	return action.execute(_state, _dice(rolls))


func _end_turns_until(who: Combatant) -> void:
	while _state.active() != who:
		_run(EndTurnAction.new(_state.active()))


func _events_of(events: Array[CombatEvent], script: Script) -> Array[CombatEvent]:
	var found: Array[CombatEvent] = []
	for event in events:
		if event.get_script() == script:
			found.append(event)
	return found


## Le Guerrier agrippe le gobelin, qui rate sa sauvegarde (Dextérité :
## 3 + 2 = 5 contre DD 13).
func _grapple_goblin() -> void:
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE), [3])
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()


# --- Jets de sauvegarde --------------------------------------------------------


func test_saving_throw_bonus_adds_proficiency() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	# Guerrier : Force et Constitution ; Roublard : Dextérité et Intelligence.
	assert_int(SavingThrows.bonus(_fighter, Abilities.Ability.STRENGTH)).is_equal(5)
	assert_int(SavingThrows.bonus(_fighter, Abilities.Ability.DEXTERITY)).is_equal(1)
	assert_int(SavingThrows.bonus(_rogue, Abilities.Ability.DEXTERITY)).is_equal(5)
	assert_int(SavingThrows.bonus(_rogue, Abilities.Ability.STRENGTH)).is_equal(-1)
	# Un gobelin n'a aucune maîtrise de sauvegarde.
	assert_int(SavingThrows.bonus(_goblin(), Abilities.Ability.STRENGTH)).is_equal(-1)
	assert_int(SavingThrows.bonus(_goblin(), Abilities.Ability.DEXTERITY)).is_equal(2)


func test_the_target_picks_its_best_save() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	assert_int(SavingThrows.choice(_state, _goblin(), 13)).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(SavingThrows.choice(_state, _fighter, 13)).is_equal(Abilities.Ability.STRENGTH)
	# Dextérité +2 contre DD 13 : réussite de 11 à 20, une chance sur deux.
	assert_float(SavingThrows.fail_chance(_state, _goblin(), 13)).is_equal_approx(0.5, 0.0001)


func test_dodging_gives_advantage_on_dexterity_saves() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	Effects.add_effect(_state, Effect.new(Effect.DODGING, _goblin(), _goblin(), Effect.Expiry.START_OF_SOURCE_TURN))
	assert_int(SavingThrows.mode(_state, _goblin(), Abilities.Ability.DEXTERITY)).is_equal(Dice.RollMode.ADVANTAGE)
	assert_int(SavingThrows.mode(_state, _goblin(), Abilities.Ability.STRENGTH)).is_equal(Dice.RollMode.NORMAL)
	assert_float(SavingThrows.fail_chance(_state, _goblin(), 13)).is_equal_approx(0.25, 0.0001)


func test_an_unconscious_creature_fails_strength_and_dexterity_saves() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_goblin().knocked_out = true
	assert_bool(SavingThrows.auto_fails(_goblin(), Abilities.Ability.DEXTERITY)).is_true()
	assert_bool(SavingThrows.auto_fails(_goblin(), Abilities.Ability.STRENGTH)).is_true()
	assert_bool(SavingThrows.auto_fails(_goblin(), Abilities.Ability.CONSTITUTION)).is_false()
	assert_float(SavingThrows.fail_chance(_state, _goblin(), 13)).is_equal(1.0)
	# Aucun dé lancé : l'échec est automatique.
	var events := _run(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE))
	var save := _events_of(events, SavingThrowRolledEvent)[0] as SavingThrowRolledEvent
	assert_bool(save.auto_failed).is_true()
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()


# --- Frappe à mains nues : dégâts ---------------------------------------------------


func test_unarmed_strike_deals_one_plus_strength() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)], [], true)
	var unarmed := WeaponDef.unarmed_strike()
	assert_int(_fighter.attack_bonus(unarmed)).is_equal(5)
	# 15 + 5 = 20 contre CA 15 : touché. 1 + 3 contondants, sans dé : ni
	# Savage Attacker (ce n'est pas une arme) ni Great Weapon Fighting.
	var events := _run(AttackAction.new(_fighter, _goblin(), unarmed), [15])
	assert_object(_state.pending).is_null()
	var damage := _events_of(events, DamageDealtEvent)[0] as DamageDealtEvent
	assert_int(damage.amount).is_equal(4)
	assert_int(damage.damage_type).is_equal(DamageType.Type.BLUDGEONING)
	assert_bool(_state.action_used).is_true()


func test_a_critical_unarmed_strike_has_no_dice_to_double() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	var events := _run(AttackAction.new(_fighter, _goblin(), WeaponDef.unarmed_strike()), [20])
	assert_int((_events_of(events, DamageDealtEvent)[0] as DamageDealtEvent).amount).is_equal(4)


func test_a_weak_rogue_punches_for_nothing_and_without_sneak_attack() -> void:
	# Force 8 : +1 au jet, 1 - 1 = 0 dégât. Pas d'Attaque sournoise : ni
	# Finesse ni arme à distance, même avec le Guerrier au contact.
	_fight(Vector2i(4, 2), Vector2i(2, 2), [Vector2i(3, 2)])
	_end_turns_until(_rogue)
	var events := _run(AttackAction.new(_rogue, _goblin(), WeaponDef.unarmed_strike()), [15])
	assert_int((_events_of(events, DamageDealtEvent)[0] as DamageDealtEvent).amount).is_equal(0)
	assert_bool(_rogue.turn_uses.has(Feature.SNEAK_ATTACK)).is_false()


func test_an_unarmed_strike_needs_no_hand() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_fighter.held.assign([_weapon(_fighter, &"greatsword"), _weapon(_fighter, &"flail")])
	var attack := AttackAction.new(_fighter, _goblin(), WeaponDef.unarmed_strike())
	assert_str(attack.validate(_state)).is_empty()
	assert_array(attack.hands_plan(_state).steps).is_empty()


func test_no_damage_reroll_offered_for_an_unarmed_strike() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)], [], true)
	_state.inspiration_offer = CombatState.InspirationOffer.ON_EVERY_DIE
	_run(AttackAction.new(_fighter, _goblin(), WeaponDef.unarmed_strike()), [15])
	# Le d20 peut être relancé ; pas les dégâts, qui n'ont pas de dé.
	assert_object(_state.pending).is_instanceof(InspirationWindow)
	_run(DeclineInspirationAction.new(_fighter))
	assert_object(_state.pending).is_null()


func test_a_goblin_may_punch_too() -> void:
	# Toute créature peut frapper à mains nues ; l'IA des gobelins ne le fait
	# jamais (voir EnemyAI).
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_end_turns_until(_goblin())
	assert_str(AttackAction.new(_goblin(), _fighter, WeaponDef.unarmed_strike()).validate(_state)).is_empty()


# --- Agripper ----------------------------------------------------------------------


func test_grapple_dc_is_eight_plus_strength_and_proficiency() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	assert_int(UnarmedStrikeAction.dc(_fighter)).is_equal(13)
	assert_int(UnarmedStrikeAction.dc(_rogue)).is_equal(9)


func test_a_failed_save_grapples_the_target() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	var events := _run(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE), [3])
	var save := _events_of(events, SavingThrowRolledEvent)[0] as SavingThrowRolledEvent
	assert_int(save.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(save.total()).is_equal(5)
	assert_int(save.dc).is_equal(13)
	assert_bool(save.success).is_false()
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()
	assert_array(Grappling.grapplers_of(_state, _goblin())).contains_exactly([_fighter])
	assert_array(Grappling.grappled_by(_state, _fighter)).contains_exactly([_goblin()])
	assert_bool(_state.action_used).is_true()
	# Condition Agrippé : vitesse 0.
	assert_int(Movement.speed_in_squares(_state, _goblin())).is_equal(0)


func test_a_successful_save_avoids_the_grapple() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE), [11])
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_false()
	assert_bool(_state.action_used).is_true()


func test_grapple_needs_the_target_within_reach() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(4, 2)])
	assert_str(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE).validate(_state)).is_equal(
		Action.TARGET_OUT_OF_REACH
	)
	assert_str(UnarmedStrikeAction.new(_fighter, _rogue, GRAPPLE).validate(_state)).is_equal(Action.TARGET_NOT_ENEMY)


func test_grapple_or_shove_no_more_than_one_size_larger() -> void:
	_fight(Vector2i(2, 2), Vector2i(4, 3), [Vector2i(3, 2)])
	# Un gobelin Grand : le Guerrier (Moyen) peut, le Roublard (Petit) non.
	_goblin().definition.size = CharacterDef.Size.LARGE
	assert_str(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE).validate(_state)).is_empty()
	_end_turns_until(_rogue)
	assert_str(UnarmedStrikeAction.new(_rogue, _goblin(), GRAPPLE).validate(_state)).is_equal(Action.TARGET_TOO_LARGE)
	assert_str(UnarmedStrikeAction.new(_rogue, _goblin(), SHOVE).validate(_state)).is_equal(Action.TARGET_TOO_LARGE)


func test_grappling_takes_a_hand() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	assert_int(Grappling.free_hands(_state, _fighter)).is_equal(1)
	_grapple_goblin()
	assert_int(Grappling.free_hands(_state, _fighter)).is_equal(0)
	# L'épée à deux mains demande les deux : il faut d'abord lâcher prise.
	var greatsword := Hands.for_attack(
		_state, _fighter, _weapon(_fighter, &"greatsword"), Targeting.AttackKind.MELEE, true
	)
	assert_str(greatsword.reason).is_equal(Action.GRAPPLING_HAND)
	# Le fléau, d'une main : ranger l'épée pendant l'attaque, sortir le fléau
	# par l'interaction gratuite.
	var flail := Hands.for_attack(_state, _fighter, _weapon(_fighter, &"flail"), Targeting.AttackKind.MELEE, true)
	assert_bool(flail.is_possible()).is_true()
	assert_int(flail.steps.size()).is_equal(2)


func test_grapple_frees_a_hand_during_the_attack_action() -> void:
	# Deux dagues en main : le Roublard en range une pendant l'attaque.
	_fight(Vector2i(4, 2), Vector2i(2, 2), [Vector2i(3, 2)])
	_end_turns_until(_rogue)
	var dagger := _weapon(_rogue, &"dagger")
	_rogue.held.assign([dagger, dagger])
	var grapple := UnarmedStrikeAction.new(_rogue, _goblin(), GRAPPLE)
	assert_int(grapple.hands_plan(_state).steps.size()).is_equal(1)
	# Dextérité +2 : 5 + 2 = 7 contre DD 9.
	_run(grapple, [5])
	assert_int(_rogue.held.size()).is_equal(1)
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()
	assert_int(Grappling.free_hands(_state, _rogue)).is_equal(0)


func test_cannot_grapple_the_same_target_twice() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	_run(EndTurnAction.new(_fighter))
	_end_turns_until(_fighter)
	assert_str(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE).validate(_state)).is_equal(
		Action.ALREADY_GRAPPLING
	)


func test_grappled_attacks_others_with_disadvantage() -> void:
	_fight(Vector2i(2, 2), Vector2i(4, 2), [Vector2i(3, 2)])
	_grapple_goblin()
	var scimitar := _weapon(_goblin(), &"scimitar")
	var on_rogue := AdvantageResolver.for_attack(_state, _goblin(), _rogue, scimitar)
	assert_array(on_rogue.disadvantages).contains([AdvantageResolver.ATTACKER_GRAPPLED])
	var on_fighter := AdvantageResolver.for_attack(_state, _goblin(), _fighter, scimitar)
	assert_array(on_fighter.disadvantages).not_contains([AdvantageResolver.ATTACKER_GRAPPLED])


func test_dodge_is_lost_at_speed_zero() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	Effects.add_effect(_state, Effect.new(Effect.DODGING, _goblin(), _goblin(), Effect.Expiry.START_OF_SOURCE_TURN))
	var greatsword := _weapon(_fighter, &"greatsword")
	assert_array(AdvantageResolver.for_attack(_state, _fighter, _goblin(), greatsword).disadvantages).not_contains(
		[AdvantageResolver.TARGET_DODGING]
	)
	assert_int(SavingThrows.mode(_state, _goblin(), Abilities.Ability.DEXTERITY)).is_equal(Dice.RollMode.NORMAL)


func test_grappled_and_prone_cannot_stand_up() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	Effects.add_effect(_state, Effect.new(Effect.PRONE, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED))
	_end_turns_until(_goblin())
	assert_int(_state.movement_left).is_equal(0)
	assert_str(StandUpAction.new(_goblin()).validate(_state)).is_equal(Action.NOT_ENOUGH_MOVEMENT)
	assert_str(MoveAction.new(_goblin(), Vector2i(4, 2)).validate(_state)).is_equal(Action.NOT_ENOUGH_MOVEMENT)


func test_the_grappler_drags_its_target_at_double_cost() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	# Le gobelin suit, sans attaque d'opportunité : il ne quitte pas son
	# allonge. Chaque case coûte 2 (une taille de moins seulement).
	var events := _run(MoveAction.new(_fighter, Vector2i(1, 2)))
	assert_object(_state.pending).is_null()
	assert_that(_fighter.position).is_equal(Vector2i(1, 2))
	assert_that(_goblin().position).is_equal(Vector2i(2, 2))
	assert_int(_state.movement_left).is_equal(4)
	var moves := _events_of(events, CombatantMovedEvent)
	assert_int(moves.size()).is_equal(2)
	assert_bool((moves[1] as CombatantMovedEvent).forced).is_true()
	assert_object((moves[1] as CombatantMovedEvent).combatant).is_same(_goblin())
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()


func test_dragging_does_not_pass_through_others() -> void:
	_fight(Vector2i(2, 2), Vector2i(1, 2), [Vector2i(3, 2)])
	_grapple_goblin()
	var path := Movement.find_path(_state, _fighter, Vector2i(0, 2))
	assert_array(path).not_contains([Vector2i(1, 2)])
	assert_int(Movement.path_cost(_state, _fighter, path)).is_equal(4)


func test_escape_with_acrobatics() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	_end_turns_until(_goblin())
	# Acrobaties +2 (mieux qu'Athlétisme -1) : 11 + 2 = 13 contre DD 13.
	var events := _run(EscapeGrappleAction.new(_goblin()), [11])
	var attempt := _events_of(events, EscapeAttemptedEvent)[0] as EscapeAttemptedEvent
	assert_str(attempt.skill).is_equal(CharacterDef.ACROBATICS)
	assert_bool(attempt.success).is_true()
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_false()
	assert_bool(_state.action_used).is_true()
	assert_int(_events_of(events, GrappleEndedEvent).size()).is_equal(1)


func test_a_failed_escape_keeps_the_grapple() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	_end_turns_until(_goblin())
	_run(EscapeGrappleAction.new(_goblin()), [10])
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_true()
	assert_str(EscapeGrappleAction.new(_goblin()).validate(_state)).is_equal(Action.ACTION_ALREADY_USED)


func test_escape_needs_a_grapple() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	assert_str(EscapeGrappleAction.new(_fighter).validate(_state)).is_equal(Action.NOT_GRAPPLED)


func test_releasing_is_free() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	_run(EndTurnAction.new(_fighter))
	_end_turns_until(_fighter)
	var events := _run(ReleaseGrappleAction.new(_fighter, _goblin()))
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_false()
	assert_bool(_state.action_used).is_false()
	assert_int(Grappling.free_hands(_state, _fighter)).is_equal(1)
	assert_str((_events_of(events, GrappleEndedEvent)[0] as GrappleEndedEvent).reason).is_equal(
		GrappleEndedEvent.RELEASED
	)
	assert_str(ReleaseGrappleAction.new(_fighter, _goblin()).validate(_state)).is_equal(Action.NOT_GRAPPLING)


func test_the_grapple_ends_when_the_grappler_drops() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	var events := HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_false()
	assert_str((_events_of(events, GrappleEndedEvent)[0] as GrappleEndedEvent).reason).is_equal(
		GrappleEndedEvent.GRAPPLER_DOWN
	)


func test_the_grapple_ends_when_the_target_is_pushed_away() -> void:
	# Le Roublard repousse en diagonale le gobelin agrippé par le Guerrier.
	_fight(Vector2i(2, 2), Vector2i(2, 1), [Vector2i(3, 2)])
	_grapple_goblin()
	_end_turns_until(_rogue)
	_run(UnarmedStrikeAction.new(_rogue, _goblin(), SHOVE), [1])
	var events := _run(ChooseShoveAction.new(_rogue, true))
	assert_that(_goblin().position).is_equal(Vector2i(4, 3))
	assert_bool(Grappling.is_grappled(_state, _goblin())).is_false()
	assert_str((_events_of(events, GrappleEndedEvent)[0] as GrappleEndedEvent).reason).is_equal(
		GrappleEndedEvent.DISTANCE
	)


func test_grappling_reveals_a_hidden_attacker() -> void:
	_fight(Vector2i(4, 2), Vector2i(2, 2), [Vector2i(3, 2)])
	_end_turns_until(_rogue)
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _rogue, _rogue, Effect.Expiry.UNTIL_REMOVED, 20))
	_run(UnarmedStrikeAction.new(_rogue, _goblin(), GRAPPLE), [1])
	assert_bool(Stealth.is_hidden(_state, _rogue)).is_false()


# --- Pousser ------------------------------------------------------------------------


func test_a_failed_shove_asks_push_or_prone() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), SHOVE), [3])
	var window := _state.pending as ShoveWindow
	assert_object(window).is_not_null()
	assert_object(window.decider).is_same(_fighter)
	assert_that(window.push_cell).is_equal(Vector2i(4, 2))
	_run(ChooseShoveAction.new(_fighter, false))
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.PRONE)).is_true()
	assert_that(_goblin().position).is_equal(Vector2i(3, 2))


func test_a_shove_pushes_five_feet_away() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), SHOVE), [3])
	var events := _run(ChooseShoveAction.new(_fighter, true))
	assert_that(_goblin().position).is_equal(Vector2i(4, 2))
	assert_bool((_events_of(events, CombatantMovedEvent)[0] as CombatantMovedEvent).forced).is_true()
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.PRONE)).is_false()


func test_a_successful_shove_save_changes_nothing() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), SHOVE), [12])
	assert_object(_state.pending).is_null()
	assert_that(_goblin().position).is_equal(Vector2i(3, 2))


func test_the_push_goes_aside_when_straight_back_is_blocked() -> void:
	var tree: Array[Vector2i] = [Vector2i(4, 2)]
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)], tree)
	assert_that(Grappling.push_cell(_state, _fighter, _goblin())).is_equal(Vector2i(4, 1))


func test_with_nowhere_to_push_the_target_falls_prone() -> void:
	var wall: Array[Vector2i] = [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)]
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)], wall)
	assert_that(Grappling.push_cell(_state, _fighter, _goblin())).is_equal(CombatState.NO_CELL)
	_run(UnarmedStrikeAction.new(_fighter, _goblin(), SHOVE), [3])
	assert_object(_state.pending).is_null()
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.PRONE)).is_true()


# --- Attaque d'opportunité ------------------------------------------------------------


## Le gobelin, au contact du Guerrier, s'éloigne : fenêtre de réaction.
func _goblin_walks_away() -> void:
	_end_turns_until(_goblin())
	_run(MoveAction.new(_goblin(), Vector2i(5, 2)))
	assert_object(_state.pending).is_instanceof(ReactionWindow)


func test_opportunity_attack_with_an_unarmed_strike() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_goblin_walks_away()
	assert_array(OpportunityAttacks.opportunity_weapons(_state, _fighter)).contains([WeaponDef.unarmed_strike()])
	var events := _run(OpportunityAttackAction.new(_fighter, WeaponDef.unarmed_strike()), [15])
	assert_int((_events_of(events, DamageDealtEvent)[0] as DamageDealtEvent).amount).is_equal(4)
	assert_that(_goblin().position).is_equal(Vector2i(5, 2))


func test_an_opportunity_grapple_stops_the_move() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_goblin_walks_away()
	_run(UnarmedStrikeAction.reaction(_fighter, GRAPPLE), [3])
	assert_object(_state.pending).is_null()
	assert_bool(_fighter.reaction_available).is_false()
	assert_that(_goblin().position).is_equal(Vector2i(3, 2))
	assert_int(_state.movement_left).is_equal(0)


func test_an_opportunity_shove_prone_stops_the_move() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_goblin_walks_away()
	_run(UnarmedStrikeAction.reaction(_fighter, SHOVE), [3])
	_run(ChooseShoveAction.new(_fighter, false))
	assert_that(_goblin().position).is_equal(Vector2i(3, 2))
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.PRONE)).is_true()
	# Il garde son déplacement : il peut se relever et repartir.
	assert_int(_state.movement_left).is_equal(6)


func test_an_opportunity_grapple_needs_a_hand_already_free() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_fighter.held.assign([_weapon(_fighter, &"greatsword"), _weapon(_fighter, &"flail")])
	_goblin_walks_away()
	assert_str(UnarmedStrikeAction.reaction(_fighter, GRAPPLE).validate(_state)).is_equal(Action.NO_FREE_HAND)
	assert_str(UnarmedStrikeAction.reaction(_fighter, SHOVE).validate(_state)).is_empty()


func test_without_a_melee_weapon_in_hand_a_character_still_threatens() -> void:
	# Le Roublard tient son arc : il peut frapper à mains nues.
	_fight(Vector2i(6, 6), Vector2i(2, 2), [Vector2i(3, 2)])
	_rogue.held.assign([_weapon(_rogue, &"shortbow")])
	assert_object(OpportunityAttacks.opportunity_weapon(_state, _rogue)).is_same(WeaponDef.unarmed_strike())
	_end_turns_until(_goblin())
	_run(MoveAction.new(_goblin(), Vector2i(5, 2)))
	assert_object(_state.pending.decider).is_same(_rogue)
	assert_object(OpportunityAttackAction.new(_rogue).weapon).is_same(WeaponDef.unarmed_strike())


func test_a_goblin_without_a_melee_weapon_in_hand_does_not_threaten() -> void:
	# Il pourrait frapper à mains nues, mais ne le fait jamais.
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_goblin().held.assign([_weapon(_goblin(), &"shortbow")])
	assert_object(OpportunityAttacks.opportunity_weapon(_state, _goblin())).is_null()
	_run(MoveAction.new(_fighter, Vector2i(1, 2)))
	assert_object(_state.pending).is_null()


# --- IA --------------------------------------------------------------------------------


func test_ai_never_reacts_with_bare_hands() -> void:
	_fight(Vector2i(6, 6), Vector2i(2, 2), [Vector2i(3, 2)])
	_rogue.held.assign([_weapon(_rogue, &"shortbow")])
	_end_turns_until(_goblin())
	_run(MoveAction.new(_goblin(), Vector2i(5, 2)))
	assert_object(EnemyAI.decide(_state)).is_instanceof(DeclineReactionAction)


func test_a_grappled_goblin_attacks_its_grappler() -> void:
	# Le Roublard est plus faible et au contact, mais l'attaquer serait au
	# désavantage : le gobelin frappe le Guerrier qui l'agrippe.
	_fight(Vector2i(2, 2), Vector2i(4, 2), [Vector2i(3, 2)])
	_grapple_goblin()
	_end_turns_until(_goblin())
	var action := EnemyAI.next_action(_state, _goblin()) as AttackAction
	assert_object(action).is_not_null()
	assert_object(action.target).is_same(_fighter)


func test_a_grappled_goblin_without_weapon_escapes() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	_grapple_goblin()
	var goblin := _goblin()
	goblin.held.clear()
	goblin.lost.assign([&"scimitar", &"shortbow"])
	_end_turns_until(goblin)
	assert_object(EnemyAI.next_action(_state, goblin)).is_instanceof(EscapeGrappleAction)


# --- Enregistrement ----------------------------------------------------------------------


func _round_trip(action: Action, actor: Combatant) -> Action:
	var entry := action.to_dict()
	assert_dict(entry).is_not_empty()
	var json: Dictionary = JSON.parse_string(JSON.stringify(entry))
	return CombatRecord.action_from_dict(_state, actor, json)


func test_unarmed_choices_are_recorded() -> void:
	_fight(Vector2i(2, 2), Vector2i(0, 6), [Vector2i(3, 2)])
	var punch := (
		_round_trip(AttackAction.new(_fighter, _goblin(), WeaponDef.unarmed_strike()), _fighter) as AttackAction
	)
	assert_object(punch.weapon).is_same(WeaponDef.unarmed_strike())
	var grapple := _round_trip(UnarmedStrikeAction.new(_fighter, _goblin(), GRAPPLE), _fighter) as UnarmedStrikeAction
	assert_int(grapple.mode).is_equal(GRAPPLE)
	assert_object(grapple.target).is_same(_goblin())
	var reaction := _round_trip(UnarmedStrikeAction.reaction(_fighter, SHOVE), _fighter) as UnarmedStrikeAction
	assert_bool(reaction.opportunity).is_true()
	assert_int(reaction.mode).is_equal(SHOVE)
	assert_bool((_round_trip(ChooseShoveAction.new(_fighter, true), _fighter) as ChooseShoveAction).push).is_true()
	assert_object(_round_trip(EscapeGrappleAction.new(_goblin()), _goblin())).is_instanceof(EscapeGrappleAction)
	var release := _round_trip(ReleaseGrappleAction.new(_fighter, _goblin()), _fighter) as ReleaseGrappleAction
	assert_object(release.target).is_same(_goblin())
	var unarmed_reaction := (
		_round_trip(OpportunityAttackAction.new(_fighter, WeaponDef.unarmed_strike()), _fighter)
		as OpportunityAttackAction
	)
	assert_object(unarmed_reaction.weapon).is_same(WeaponDef.unarmed_strike())
