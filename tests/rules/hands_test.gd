## Objets en main et au sol (SRD 5.2.1) : deux mains, une arme sortie ou
## rangée pendant l'attaque (action Attaque), une interaction gratuite par
## tour, l'action Utiliser pour la deuxième, les armes lancées qui restent
## au sol, et l'inconscient qui lâche ce qu'il tient.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


## Guerrier complet en (0, 0), Roublard en (0, 2), gobelins aux cases
## données (40 PV, pour qu'ils ne tombent pas). Le Guerrier joue d'abord ;
## le Roublard refuse l'échange d'initiative d'Alert.
func _fight(goblin_cells: Array[Vector2i]) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	# Sans Savage Attacker ni Inspiration : pas de décision en cours de route.
	var fighter := Fixtures.full_fighter()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells), party)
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


func _weapon(who: Combatant, id: StringName) -> WeaponDef:
	return who.definition.weapon_by_id(id)


func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(_state)).is_empty()
	return action.execute(_state, _dice(rolls))


func _end_turns_until(who: Combatant) -> void:
	while _state.active() != who:
		_run(EndTurnAction.new(_state.active()))


# --- En main au début --------------------------------------------------------


func test_each_starts_with_its_main_weapon_in_hand() -> void:
	_fight([Vector2i(5, 0)])
	assert_array(_fighter.held).contains_exactly([_weapon(_fighter, &"greatsword")])
	assert_array(_rogue.held).contains_exactly([_weapon(_rogue, &"shortsword")])
	assert_array(_goblins()[0].held).contains_exactly([_goblins()[0].definition.weapons[0]])


func test_an_encounter_can_put_another_weapon_in_hand() -> void:
	var placement := EnemyPlacement.new()
	placement.character = Fixtures.full_goblin()
	placement.cell = Vector2i(5, 0)
	placement.held = [Fixtures.shortbow()]
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [])
	encounter.enemies = [placement]
	var state := CombatState.create(encounter, Fixtures.fighter())
	var goblin := state.combatants[1]
	assert_int(goblin.held.size()).is_equal(1)
	assert_str(goblin.held[0].id).is_equal("shortbow")
	# Son arme à lui, celle de sa fiche.
	assert_object(goblin.held[0]).is_same(goblin.definition.weapon_by_id(&"shortbow"))


func test_a_sheet_can_put_another_weapon_in_hand() -> void:
	var definition := Fixtures.full_fighter()
	var flail := definition.weapon_by_id(&"flail")
	definition.held_at_start = [flail]
	assert_array(Combatant.new(definition, Combatant.Side.PLAYER).held).contains_exactly([flail])


# --- Changer d'arme ------------------------------------------------------------


func test_drawing_another_weapon_is_part_of_the_attack() -> void:
	_fight([Vector2i(1, 0)])
	var flail := _weapon(_fighter, &"flail")
	var plan := AttackAction.new(_fighter, _goblins()[0], flail).hands_plan(_state)
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.DRAW)
	assert_bool(plan.during_attack).is_true()
	assert_bool(plan.uses_interaction).is_false()
	_run(AttackAction.new(_fighter, _goblins()[0], flail), [5])
	# L'épée à deux mains se tient d'une main : le fléau va dans l'autre.
	assert_array(_fighter.held).contains_exactly([_weapon(_fighter, &"greatsword"), flail])
	assert_bool(_state.object_interaction_used).is_false()


func test_a_two_handed_attack_frees_the_other_hand() -> void:
	_fight([Vector2i(1, 0)])
	var flail := _weapon(_fighter, &"flail")
	_fighter.held.append(flail)
	var greatsword := _weapon(_fighter, &"greatsword")
	var plan := AttackAction.new(_fighter, _goblins()[0], greatsword).hands_plan(_state)
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.STOW)
	assert_object(plan.steps[0].item).is_same(flail)
	_run(AttackAction.new(_fighter, _goblins()[0], greatsword), [5])
	assert_array(_fighter.held).contains_exactly([greatsword])
	assert_int(Inventory.stowed(_fighter, flail)).is_equal(1)


func test_a_second_change_takes_the_free_interaction() -> void:
	_fight([Vector2i(6, 0)])
	_end_turns_until(_rogue)
	# Épée courte en main ; l'arc demande de la ranger et de sortir l'arc.
	var bow := _weapon(_rogue, &"shortbow")
	var plan := AttackAction.new(_rogue, _goblins()[0], bow).hands_plan(_state)
	assert_int(plan.steps.size()).is_equal(2)
	assert_bool(plan.during_attack).is_true()
	assert_bool(plan.uses_interaction).is_true()
	_run(AttackAction.new(_rogue, _goblins()[0], bow), [5])
	assert_array(_rogue.held).contains_exactly([bow])
	assert_bool(_state.object_interaction_used).is_true()


func test_three_changes_are_too_many_for_one_turn() -> void:
	_fight([Vector2i(6, 0)])
	_end_turns_until(_rogue)
	_rogue.held.append(_weapon(_rogue, &"dagger"))
	var attack := AttackAction.new(_rogue, _goblins()[0], _weapon(_rogue, &"shortbow"))
	assert_str(attack.validate(_state)).is_equal(Action.TOO_MANY_HAND_STEPS)


func test_without_the_free_interaction_only_one_change() -> void:
	_fight([Vector2i(6, 0)])
	_end_turns_until(_rogue)
	# L'interaction gratuite est déjà faite : l'arc demanderait deux gestes
	# (ranger l'épée courte, sortir l'arc), l'attaque n'en permet qu'un.
	_state.object_interaction_used = true
	var attack := AttackAction.new(_rogue, _goblins()[0], _weapon(_rogue, &"shortbow"))
	assert_str(attack.validate(_state)).is_equal(Action.TOO_MANY_HAND_STEPS)


func test_off_hand_attack_can_only_use_the_free_interaction() -> void:
	_fight([Vector2i(1, 2)])
	_end_turns_until(_rogue)
	_run(AttackAction.new(_rogue, _goblins()[0], _weapon(_rogue, &"shortsword")), [5])
	var off_hand := AttackAction.new(_rogue, _goblins()[0], _weapon(_rogue, &"dagger"))
	off_hand.off_hand = true
	# La dague est rangée : l'interaction gratuite la sort.
	assert_str(off_hand.validate(_state)).is_empty()
	_state.object_interaction_used = true
	assert_str(off_hand.validate(_state)).is_equal(Action.TOO_MANY_HAND_STEPS)


func test_two_daggers_in_hand_make_two_different_weapons() -> void:
	_fight([Vector2i(1, 2)])
	_end_turns_until(_rogue)
	var dagger := _weapon(_rogue, &"dagger")
	_rogue.held.assign([dagger, dagger])
	_run(AttackAction.new(_rogue, _goblins()[0], dagger), [5])
	var off_hand := AttackAction.new(_rogue, _goblins()[0], dagger)
	off_hand.off_hand = true
	assert_str(off_hand.validate(_state)).is_empty()


func test_off_hand_needs_a_hand_other_than_the_one_that_struck() -> void:
	# Le Roublard agrippe le gobelin d'une main et frappe de la dague tenue
	# dans l'autre : aucune main pour sortir l'épée courte.
	_fight([Vector2i(1, 2)])
	_end_turns_until(_rogue)
	var goblin := _goblins()[0]
	Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, goblin, _rogue, Effect.Expiry.UNTIL_REMOVED))
	var dagger := _weapon(_rogue, &"dagger")
	_rogue.held.assign([dagger])
	_run(AttackAction.new(_rogue, goblin, dagger), [2])
	var off_hand := AttackAction.new(_rogue, goblin, _weapon(_rogue, &"shortsword"))
	off_hand.off_hand = true
	assert_str(off_hand.validate(_state)).is_equal(Action.NO_FREE_HAND)


func test_grappling_with_both_hands_leaves_none_for_a_weapon_or_a_third_grapple() -> void:
	_fight([Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)])
	var goblins := _goblins()
	_fighter.held.clear()
	for goblin: Combatant in goblins.slice(0, 2):
		Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, goblin, _fighter, Effect.Expiry.UNTIL_REMOVED))
	var flail := AttackAction.new(_fighter, goblins[0], _weapon(_fighter, &"flail"))
	assert_str(flail.validate(_state)).is_equal(Action.GRAPPLING_HAND)
	var third := UnarmedStrikeAction.new(_fighter, goblins[2], UnarmedStrikeAction.Mode.GRAPPLE)
	assert_str(third.validate(_state)).is_equal(Action.GRAPPLING_HAND)


# --- Armes lancées -------------------------------------------------------------


func test_a_javelin_is_drawn_and_thrown_with_the_free_hand() -> void:
	_fight([Vector2i(5, 0)])
	var javelin := _weapon(_fighter, &"javelin")
	var plan := AttackAction.new(_fighter, _goblins()[0], javelin).hands_plan(_state)
	assert_array(plan.steps).is_empty()
	_run(AttackAction.new(_fighter, _goblins()[0], javelin), [15, 3])
	assert_int(_fighter.quantity(javelin)).is_equal(7)
	assert_array(_fighter.held).contains_exactly([_weapon(_fighter, &"greatsword")])
	# Il tombe sur la case de la cible.
	assert_int(GroundItems.items_at(_state, Vector2i(5, 0)).size()).is_equal(1)
	assert_str(GroundItems.items_at(_state, Vector2i(5, 0))[0].item.id).is_equal("javelin")


func test_a_missed_throw_also_lands_on_the_target_cell() -> void:
	_fight([Vector2i(5, 0)])
	_run(AttackAction.new(_fighter, _goblins()[0], _weapon(_fighter, &"javelin")), [2])
	assert_int(GroundItems.items_at(_state, Vector2i(5, 0)).size()).is_equal(1)


func test_throwing_needs_a_free_hand() -> void:
	_fight([Vector2i(5, 0)])
	_fighter.held.append(_weapon(_fighter, &"flail"))
	var plan := AttackAction.new(_fighter, _goblins()[0], _weapon(_fighter, &"javelin")).hands_plan(_state)
	# Il range le fléau pendant l'attaque.
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.STOW)
	assert_str(plan.steps[0].item.id).is_equal("flail")


func test_a_dagger_in_hand_is_the_one_thrown() -> void:
	_fight([Vector2i(5, 2)])
	_end_turns_until(_rogue)
	var dagger := _weapon(_rogue, &"dagger")
	_rogue.held.append(dagger)
	_run(AttackAction.new(_rogue, _goblins()[0], dagger), [15, 2])
	assert_array(_rogue.held).contains_exactly([_weapon(_rogue, &"shortsword")])
	assert_int(_rogue.quantity(dagger)).is_equal(1)


func test_a_blind_throw_lands_on_the_aimed_cell() -> void:
	_fight([Vector2i(5, 0)])
	var goblin := _goblins()[0]
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, goblin, goblin, Effect.Expiry.UNTIL_REMOVED, 20))
	_run(AttackAction.at_cell(_fighter, Vector2i(4, 1), _weapon(_fighter, &"javelin")))
	assert_int(GroundItems.items_at(_state, Vector2i(4, 1)).size()).is_equal(1)


# --- Ramasser ------------------------------------------------------------------


func test_picking_up_takes_the_free_interaction_then_the_utilize_action() -> void:
	_fight([Vector2i(9, 7)])
	var javelin := _weapon(_fighter, &"javelin")
	_fighter.quantities[&"javelin"] = 6
	_state.ground.append(GroundItem.new(javelin, Vector2i(1, 0)))
	_state.ground.append(GroundItem.new(javelin, Vector2i(1, 1)))
	var events := _run(InteractAction.pick_up(_fighter, &"javelin", Vector2i(1, 0)))
	assert_bool((events[0] as HandsChangedEvent).utilize).is_false()
	assert_bool(_state.object_interaction_used).is_true()
	assert_bool(_state.action_used).is_false()
	assert_int(_fighter.quantity(javelin)).is_equal(7)
	assert_array(_fighter.held).contains([javelin])
	# Deuxième objet : l'action Utiliser. Il faut une main libre : on range.
	var second := InteractAction.pick_up(_fighter, &"javelin", Vector2i(1, 1))
	assert_str(second.validate(_state)).is_equal(Action.NO_FREE_HAND)
	_fighter.held.erase(javelin)
	events = _run(second)
	assert_bool((events[0] as HandsChangedEvent).utilize).is_true()
	assert_bool(_state.action_used).is_true()
	assert_int(_fighter.quantity(javelin)).is_equal(8)
	assert_array(_state.ground).is_empty()


func test_no_third_interaction_once_the_action_is_spent() -> void:
	_fight([Vector2i(9, 7)])
	_run(InteractAction.stow(_fighter, _weapon(_fighter, &"greatsword")))
	_run(InteractAction.draw(_fighter, _weapon(_fighter, &"flail")))
	var third := InteractAction.draw(_fighter, _weapon(_fighter, &"greatsword"))
	assert_str(third.validate(_state)).is_equal(Action.ACTION_ALREADY_USED)


func test_only_the_second_interaction_needs_the_utilize_action() -> void:
	_fight([Vector2i(9, 7)])
	assert_bool(InteractAction.needs_utilize(_state)).is_false()
	_run(InteractAction.stow(_fighter, _weapon(_fighter, &"greatsword")))
	assert_bool(InteractAction.needs_utilize(_state)).is_true()


func test_an_interaction_needs_its_object_and_a_free_hand() -> void:
	_fight([Vector2i(9, 7)])
	var flail := _weapon(_fighter, &"flail")
	# Le fléau est rangé : rien à ranger.
	assert_str(InteractAction.stow(_fighter, flail).validate(_state)).is_equal(Action.NOT_HELD)
	# Rien au sol en (1, 0).
	var nothing := InteractAction.pick_up(_fighter, &"javelin", Vector2i(1, 0))
	assert_str(nothing.validate(_state)).is_equal(Action.NOTHING_TO_PICK_UP)
	# Épée à deux mains et fléau en main : pas de main pour un javelot.
	_fighter.held.append(flail)
	var javelin := InteractAction.draw(_fighter, _weapon(_fighter, &"javelin"))
	assert_str(javelin.validate(_state)).is_equal(Action.NO_FREE_HAND)


func test_an_item_two_cells_away_is_out_of_reach() -> void:
	_fight([Vector2i(9, 7)])
	_state.ground.append(GroundItem.new(_weapon(_fighter, &"javelin"), Vector2i(2, 0)))
	var far := InteractAction.pick_up(_fighter, &"javelin", Vector2i(2, 0))
	assert_str(far.validate(_state)).is_equal(Action.ITEM_OUT_OF_REACH)


func test_any_dagger_joins_the_rogues_own() -> void:
	_fight([Vector2i(9, 7)])
	_state.ground.append(GroundItem.new(Fixtures.dagger(), Vector2i(1, 0)))
	_end_turns_until(_rogue)
	_rogue.position = Vector2i(1, 1)
	assert_int(GroundItems.items_in_reach(_state, _rogue).size()).is_equal(1)
	_run(InteractAction.pick_up(_rogue, &"dagger", Vector2i(1, 0)))
	assert_int(_rogue.quantity(_weapon(_rogue, &"dagger"))).is_equal(3)


func test_an_attack_can_pick_up_its_weapon() -> void:
	_fight([Vector2i(5, 0)])
	var javelin := _weapon(_fighter, &"javelin")
	_fighter.quantities[&"javelin"] = 0
	_state.ground.append(GroundItem.new(javelin, Vector2i(1, 0)))
	var plan := AttackAction.new(_fighter, _goblins()[0], javelin).hands_plan(_state)
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.PICK_UP)
	_run(AttackAction.new(_fighter, _goblins()[0], javelin), [15, 3])
	assert_int(_fighter.quantity(javelin)).is_equal(0)
	assert_int(GroundItems.items_at(_state, Vector2i(5, 0)).size()).is_equal(1)
	assert_array(GroundItems.items_at(_state, Vector2i(1, 0))).is_empty()


func test_no_javelin_left_nor_in_reach() -> void:
	_fight([Vector2i(5, 0)])
	_fighter.quantities[&"javelin"] = 0
	var attack := AttackAction.new(_fighter, _goblins()[0], _weapon(_fighter, &"javelin"))
	assert_str(attack.validate(_state)).is_equal(Action.NO_WEAPON)


# --- Inconscient ---------------------------------------------------------------


func test_falling_unconscious_drops_what_is_held() -> void:
	_fight([Vector2i(1, 0)])
	var greatsword := _weapon(_fighter, &"greatsword")
	var events := HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	var dropped: WeaponsDroppedEvent = null
	for event in events:
		if event is WeaponsDroppedEvent:
			dropped = event
	assert_object(dropped).is_not_null()
	assert_array(dropped.items).contains_exactly([greatsword])
	assert_array(_fighter.held).is_empty()
	assert_int(Inventory.carried(_fighter, greatsword)).is_equal(0)
	assert_int(GroundItems.items_at(_state, Vector2i(0, 0)).size()).is_equal(1)


func test_a_dropped_javelin_leaves_the_count() -> void:
	_fight([Vector2i(9, 7)])
	var javelin := _weapon(_fighter, &"javelin")
	_fighter.held.assign([javelin])
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	assert_int(_fighter.quantity(javelin)).is_equal(7)
	assert_int(GroundItems.items_at(_state, Vector2i(0, 0)).size()).is_equal(1)


func test_empty_hands_drop_nothing() -> void:
	_fight([Vector2i(9, 7)])
	_fighter.held.clear()
	var events := HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	assert_bool(events.any(func(event: CombatEvent) -> bool: return event is WeaponsDroppedEvent)).is_false()
	assert_array(_state.ground).is_empty()


func test_back_on_its_feet_it_picks_its_weapon_up_while_attacking() -> void:
	_fight([Vector2i(1, 0)])
	var greatsword := _weapon(_fighter, &"greatsword")
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	_fighter.heal(5)
	var plan := AttackAction.new(_fighter, _goblins()[0], greatsword).hands_plan(_state)
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.PICK_UP)
	# À terre : désavantage, deux d20.
	_run(AttackAction.new(_fighter, _goblins()[0], greatsword), [5, 5])
	assert_array(_fighter.held).contains_exactly([greatsword])
	assert_int(Inventory.carried(_fighter, greatsword)).is_equal(1)
	assert_array(_state.ground).is_empty()


func test_a_knocked_out_monster_drops_its_weapon_too() -> void:
	_fight([Vector2i(1, 0)])
	var goblin := _goblins()[0]
	goblin.hp = 2
	_fighter.lethal = false
	_run(AttackAction.new(_fighter, goblin, _weapon(_fighter, &"greatsword")), [15, 3, 3])
	assert_bool(goblin.knocked_out).is_true()
	assert_array(goblin.held).is_empty()
	assert_int(GroundItems.items_at(_state, goblin.position).size()).is_equal(1)


# --- Attaque d'opportunité ------------------------------------------------------


func test_an_opportunity_attack_needs_a_melee_weapon_in_hand() -> void:
	_fight([Vector2i(1, 0)])
	var goblin := _goblins()[0]
	assert_object(OpportunityAttacks.opportunity_weapon(_state, goblin)).is_not_null()
	goblin.held.clear()
	assert_object(OpportunityAttacks.opportunity_weapon(_state, goblin)).is_null()
	# Sans arme en main, il ne menace aucune case.
	assert_bool(OpportunityAttacks.threat_cells(_state, _fighter).is_empty()).is_true()


func test_a_greatsword_with_a_full_other_hand_cannot_strike_on_reaction() -> void:
	_fight([Vector2i(1, 0)])
	_fighter.held.append(_weapon(_fighter, &"flail"))
	# Une réaction se fait pendant le tour d'un autre : pas d'interaction.
	_end_turns_until(_rogue)
	# Le fléau, ou la frappe à mains nues ; pas l'épée.
	assert_array(OpportunityAttacks.opportunity_weapons(_state, _fighter)).contains_exactly(
		[_weapon(_fighter, &"flail"), WeaponDef.unarmed_strike()]
	)


# --- Enregistrement --------------------------------------------------------------


func test_interactions_are_recorded() -> void:
	_fight([Vector2i(9, 7)])
	_state.ground.append(GroundItem.new(_weapon(_fighter, &"javelin"), Vector2i(1, 0)))
	var actions: Array[InteractAction] = [
		InteractAction.draw(_fighter, _weapon(_fighter, &"flail")),
		InteractAction.stow(_fighter, _weapon(_fighter, &"greatsword")),
		InteractAction.pick_up(_fighter, &"javelin", Vector2i(1, 0)),
	]
	for action in actions:
		var decoded := CombatRecord.decode(CombatRecord.encode(action), _fighter, _state) as InteractAction
		assert_object(decoded).is_not_null()
		assert_int(decoded.step.kind).is_equal(action.step.kind)
		assert_object(decoded.step.item).is_same(action.step.item)
		assert_that(decoded.step.cell).is_equal(action.step.cell)
