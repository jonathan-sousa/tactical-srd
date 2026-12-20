## Action Magie (SRD « Magic ») avec la Baguette de projectiles magiques :
## « While holding it, you can expend no more than 3 charges to cast Magic
## Missile from it. » Une charge : trois fléchettes, une de plus par charge
## en plus ; chacune touche une créature que l'on voit, à 120 ft, et fait
## 1d4 + 1 dégâts de force. La dernière charge : 1d20, sur un 1 la baguette
## tombe en poussière.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant
var _wand: MagicItemDef


## Roublard (joue en premier) avec la baguette rangée (7 charges), Guerrier,
## et des gobelins à 40 PV.
func _fight(goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = []) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 2), Vector2i(0, 0)]
	var encounter := Fixtures.party_encounter(Vector2i(30, 8), starts, goblin_cells, blocked)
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
	_wand = Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(_rogue, _wand, 1)
	_rogue.quantities[_wand.id] = _wand.charges
	for goblin: Combatant in _state.combatants.slice(2):
		goblin.definition.max_hp = 40
		goblin.hp = 40


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[2 + index]


func _targets(list: Array) -> Array[Combatant]:
	var typed: Array[Combatant] = []
	typed.assign(list)
	return typed


func _cast(charges: int, targets: Array) -> MagicAction:
	return MagicAction.new(_rogue, _wand, charges, _targets(targets))


func _missile(events: Array[CombatEvent]) -> MagicMissileCastEvent:
	for event in events:
		if event is MagicMissileCastEvent:
			return event
	return null


func test_one_charge_three_darts_of_force() -> void:
	_fight([Vector2i(6, 2)])
	# Baguette rangée : on la sort avec l'interaction gratuite. Fléchettes :
	# 1d4 + 1 chacune, 2, 3, 4 : 3 + 4 + 5 = 12.
	var events := _run(_cast(1, [_goblin(), _goblin(), _goblin()]), [2, 3, 4])
	assert_bool(_state.action_used).is_true()
	assert_bool(_state.object_interaction_used).is_true()
	assert_array(_rogue.held).contains([_wand])
	assert_int(_goblin().hp).is_equal(28)
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(6)
	var missile := _missile(events)
	assert_object(missile).is_not_null()
	assert_array(missile.dart_damage).contains_exactly([3, 4, 5])
	assert_int(missile.charges_left).is_equal(6)


func test_extra_charges_add_darts_shared_between_targets() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	# Deux charges : quatre fléchettes, deux par gobelin.
	_run(_cast(2, [_goblin(0), _goblin(1), _goblin(0), _goblin(1)]), [1, 2, 3, 4])
	assert_int(_goblin(0).hp).is_equal(40 - (2 + 4))
	assert_int(_goblin(1).hp).is_equal(40 - (3 + 5))
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(5)


## Le premier gobelin tombe, et l'autre fuit (seuil de fuite de la
## rencontre) : les fléchettes qui lui étaient destinées ne le touchent plus.
func test_darts_spare_an_enemy_who_fled_in_the_meantime() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_state.encounter.flee_threshold = 1
	_goblin(0).hp = 1
	var fleeing := _goblin(1)
	_run(_cast(1, [_goblin(0), fleeing, fleeing]), [1, 2, 3])
	assert_bool(_state.combatants.has(fleeing)).is_false()
	assert_int(fleeing.hp).is_equal(40)


## Le sort et les charges se lisent sur les fiches de l'objet et de son
## sort : d'autres valeurs, un autre sort.
func test_the_item_and_its_spell_decide_the_casting() -> void:
	_fight([Vector2i(6, 2)])
	_wand.max_charges_per_use = 1
	_wand.spell.darts = 2
	_wand.spell.damage_dice = "1d6"
	_wand.spell.range_feet = 30
	assert_int(MagicAction.darts_for(_wand, 1)).is_equal(2)
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.INVALID_CHOICE)
	assert_str(_cast(2, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.INVALID_CHOICE)
	# 30 ft : six cases. Le gobelin en (6, 2) est à portée, pas en (7, 2).
	var missile := _missile(_run(_cast(1, [_goblin(), _goblin()]), [6, 5]))
	assert_array(missile.dart_damage).contains_exactly([6, 5])
	assert_int(_goblin().hp).is_equal(40 - 11)
	_goblin().cell = Vector2i(7, 2)
	assert_str(MagicAction.validate_target(_state, _rogue, _wand, _goblin())).is_equal(Action.TARGET_OUT_OF_RANGE)


func test_an_item_that_does_not_crumble_rolls_no_d20_on_its_last_charge() -> void:
	_fight([Vector2i(6, 2)])
	_wand.crumbles_on_last_charge = false
	_rogue.quantities[_wand.id] = 1
	# Pas de d20 : les trois dés sont ceux des fléchettes.
	var missile := _missile(_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [1, 1, 1]))
	assert_int(missile.last_charge_roll).is_equal(0)
	assert_bool(missile.destroyed).is_false()
	assert_array(missile.dart_damage).contains_exactly([2, 2, 2])
	assert_object(_rogue.item_by_id(_wand.id)).is_same(_wand)


func test_no_more_than_three_charges_nor_more_than_left() -> void:
	_fight([Vector2i(6, 2)])
	var goblin := _goblin()
	assert_str(_cast(4, [goblin, goblin, goblin, goblin, goblin, goblin]).validate(_state)).is_equal(
		Action.INVALID_CHOICE
	)
	_rogue.quantities[_wand.id] = 1
	assert_str(_cast(2, [goblin, goblin, goblin, goblin]).validate(_state)).is_equal(Action.NO_USES_LEFT)
	assert_str(_cast(1, [goblin, goblin]).validate(_state)).is_equal(Action.INVALID_CHOICE)


func test_targets_must_be_seen_and_within_120_feet() -> void:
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
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.TARGET_NOT_VISIBLE)
	# 25 cases : 125 ft, trop loin.
	_fight([Vector2i(25, 2)])
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	_goblin().cell = Vector2i(24, 2)
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_empty()


func test_a_dead_creature_is_no_target() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	_goblin(1).hp = 0
	_goblin(1).dead = true
	assert_str(_cast(1, [_goblin(0), _goblin(0), _goblin(1)]).validate(_state)).is_equal(Action.NO_TARGET)
	assert_str(MagicAction.validate_target(_state, _rogue, _wand, null)).is_equal(Action.NO_TARGET)


func test_the_wand_must_be_in_hand_or_drawn_with_the_free_interaction() -> void:
	_fight([Vector2i(6, 2)])
	_state.object_interaction_used = true
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.NOT_HELD)
	_state.object_interaction_used = false
	# Deux mains prises : pas de main libre pour la sortir.
	_rogue.held.append(_rogue.weapon_by_id(&"dagger"))
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.NO_FREE_HAND)
	# En main : rien à sortir, l'interaction reste libre.
	_rogue.held.clear()
	_rogue.held.append(_wand)
	_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [1, 1, 1])
	assert_bool(_state.object_interaction_used).is_false()


func test_a_wand_is_not_a_weapon() -> void:
	_fight([Vector2i(1, 2)])
	_rogue.held.append(_wand)
	assert_array(_rogue.weapons()).not_contains([_wand])
	assert_array(_rogue.melee_weapons()).not_contains([_wand])
	# Une attaque enregistrée avec la baguette ne se relit pas.
	assert_object(RecordFields.weapon(_rogue, str(_wand.id))).is_null()
	assert_object(RecordFields.item(_rogue, str(_wand.id))).is_same(_wand)


func test_the_last_charge_may_destroy_the_wand() -> void:
	_fight([Vector2i(6, 2)])
	_rogue.quantities[_wand.id] = 1
	# Dernière charge : 1d20 = 1, poussière ; puis les fléchettes, 1, 1, 1.
	var missile := _missile(_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [1, 1, 1, 1]))
	assert_int(missile.last_charge_roll).is_equal(1)
	assert_bool(missile.destroyed).is_true()
	assert_object(_rogue.item_by_id(_wand.id)).is_null()
	assert_array(_rogue.held).not_contains([_wand])
	assert_dict(PartyMember.of(_rogue).extra_items).is_empty()


func test_the_wand_survives_the_last_charge_on_anything_but_a_one() -> void:
	_fight([Vector2i(6, 2)])
	_rogue.quantities[_wand.id] = 1
	# La charge se dépense au lancer : le d20 (2) d'abord, puis les fléchettes.
	var missile := _missile(_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [2, 1, 1, 1]))
	assert_bool(missile.destroyed).is_false()
	assert_object(_rogue.item_by_id(_wand.id)).is_not_null()
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(0)
	_state.action_used = false
	assert_str(_cast(1, [_goblin(), _goblin(), _goblin()]).validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_casting_from_a_wand_keeps_the_caster_hidden() -> void:
	_fight([Vector2i(6, 2)])
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _rogue, _rogue, Effect.Expiry.UNTIL_REMOVED, 18))
	_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [1, 1, 1])
	assert_bool(Stealth.is_hidden(_state, _rogue)).is_true()


func test_darts_can_finish_a_goblin() -> void:
	_fight([Vector2i(6, 2)])
	_goblin().hp = 5
	_run(_cast(1, [_goblin(), _goblin(), _goblin()]), [4, 4, 4])
	assert_bool(_goblin().dead).is_true()
	assert_bool(_state.over).is_true()


func test_charges_are_kept_from_one_fight_to_the_next() -> void:
	_fight([Vector2i(6, 2)])
	_run(_cast(2, [_goblin(), _goblin(), _goblin(), _goblin()]), [1, 1, 1, 1])
	var member := PartyMember.of(_rogue)
	assert_dict(member.extra_items).is_equal({_wand.id: 1})
	assert_dict(member.item_charges).is_equal({_wand.id: 5})
	var read := PartyMember.from_dict(JSON.parse_string(JSON.stringify(member.to_dict())))
	assert_dict(read.item_charges).is_equal({_wand.id: 5})
	var next := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	read.apply_to(next)
	assert_int(next.quantity_of(_wand.id)).is_equal(5)
	assert_array(next.held).not_contains([next.item_by_id(_wand.id)])


func test_a_dropped_wand_keeps_its_charges() -> void:
	_fight([Vector2i(6, 2)])
	_rogue.held.clear()
	_rogue.held.append(_wand)
	_rogue.quantities[_wand.id] = 4
	GroundItems.drop_held(_state, _rogue)
	var item := GroundItems.items_at(_state, _rogue.cell)[0]
	assert_int(item.charges).is_equal(4)
	# Le Guerrier la ramasse : les charges suivent la baguette.
	_fighter.cell = Vector2i(0, 1)
	_fighter.held.clear()
	_state.object_interaction_used = false
	Hands.perform(_state, _fighter, HandStep.new(HandStep.Kind.PICK_UP, _wand, _rogue.cell))
	assert_int(_fighter.quantity_of(_wand.id)).is_equal(4)


## Le combat est gagné : les gobelins tombent.
func _win() -> void:
	for goblin: Combatant in _state.combatants.slice(2):
		HitPoints.apply_damage(_state, goblin, goblin.hp, DamageType.Type.FORCE)
	_state.check_end()
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


## Le Roublard lâche la baguette (4 charges) ; le Guerrier la ramasse.
func _wand_picked_up_by_the_fighter() -> MagicItemDef:
	_rogue.held.assign([_wand])
	_rogue.quantities[_wand.id] = 4
	GroundItems.drop_held(_state, _rogue)
	_fighter.cell = Vector2i(0, 1)
	_fighter.held.clear()
	Hands.perform(_state, _fighter, HandStep.new(HandStep.Kind.PICK_UP, _wand, _rogue.cell))
	return _fighter.item_by_id(_wand.id) as MagicItemDef


## Tout se récupère après le combat : la baguette restée au sol revient au
## Roublard avec les charges qu'elle avait (avant la 1.8.2 : celles du début).
func test_a_wand_left_on_the_ground_comes_back_with_its_charges() -> void:
	_fight([Vector2i(6, 2)])
	var before := PartyMember.of(_rogue)
	assert_dict(before.item_charges).is_equal({_wand.id: 7})
	_rogue.held.assign([_wand])
	_rogue.quantities[_wand.id] = 4
	GroundItems.drop_held(_state, _rogue)
	_win()
	assert_array(_state.ground).is_empty()
	var after := PartyMember.after_combat(before, _rogue)
	assert_dict(after.extra_items).is_equal({_wand.id: 1})
	assert_dict(after.item_charges).is_equal({_wand.id: 4})


## Ramassée par un allié, elle revient au Roublard avec les charges qui lui
## restent.
func test_a_wand_picked_up_by_an_ally_comes_back_with_its_charges() -> void:
	_fight([Vector2i(6, 2)])
	var before := PartyMember.of(_rogue)
	var wand := _wand_picked_up_by_the_fighter()
	assert_int(_fighter.quantity_of(wand.id)).is_equal(4)
	# Le Guerrier en dépense une.
	_fighter.quantities[wand.id] = 3
	_win()
	var after := PartyMember.after_combat(before, _rogue)
	assert_dict(after.extra_items).is_equal({_wand.id: 1})
	assert_dict(after.item_charges).is_equal({_wand.id: 3})
	assert_dict(PartyMember.of(_fighter).extra_items).is_empty()
	assert_array(_fighter.held).not_contains([wand])


## Détruite entre les mains d'un allié, elle ne revient pas.
func test_a_wand_destroyed_by_an_ally_is_gone() -> void:
	_fight([Vector2i(6, 2)])
	var before := PartyMember.of(_rogue)
	var wand := _wand_picked_up_by_the_fighter()
	_fighter.quantities[wand.id] = 1
	assert_bool(MagicAction.spend_charges(_state, _fighter, wand, 1, _dice([1])).destroyed).is_true()
	_win()
	var after := PartyMember.after_combat(before, _rogue)
	assert_dict(after.extra_items).is_empty()
	assert_dict(after.item_charges).is_empty()


func test_casting_is_recorded_and_read_back() -> void:
	_fight([Vector2i(6, 2), Vector2i(8, 4)])
	var entry := _cast(2, [_goblin(0), _goblin(1), _goblin(1), _goblin(0)]).to_dict()
	var decoded := CombatRecord.action_from_dict(_state, _rogue, entry) as MagicAction
	assert_object(decoded).is_not_null()
	assert_int(decoded.charges).is_equal(2)
	assert_array(decoded.targets).contains_exactly([_goblin(0), _goblin(1), _goblin(1), _goblin(0)])
	assert_object(decoded.item).is_same(_wand)


func test_charges_per_use_are_capped_by_the_charges_left() -> void:
	_fight([Vector2i(6, 2)])
	assert_int(MagicAction.max_charges(_rogue, _wand)).is_equal(_wand.max_charges_per_use)
	_rogue.quantities[_wand.id] = 1
	assert_int(MagicAction.max_charges(_rogue, _wand)).is_equal(1)
	_rogue.quantities[_wand.id] = 0
	assert_int(MagicAction.max_charges(_rogue, _wand)).is_equal(0)


func test_a_readied_spell_is_released_on_its_targets() -> void:
	_fight([Vector2i(6, 2)])
	var plan := ReadiedPlan.new(_rogue, MagicAction.ID, ReadyAction.APPEARS, WeaponDef.unarmed_strike())
	plan.item = _wand
	plan.charges = 1
	var release := plan.release_magic(_targets([_goblin(), _goblin(), _goblin()]))
	assert_bool(release.readied).is_true()
	assert_int(release.charges).is_equal(1)
	assert_bool(plan.accepts(release, null)).is_true()


## Les charges qu'on peut dépenser d'un coup : la règle de l'action Magie
## et de la Magie préparée.
func test_the_charges_reason_is_shared_by_magic_and_ready() -> void:
	_fight([Vector2i(6, 2)])
	assert_str(MagicAction.charges_reason_for(_rogue, _wand, 3)).is_empty()
	assert_str(MagicAction.charges_reason_for(_rogue, _wand, 0)).is_equal(Action.INVALID_CHOICE)
	assert_str(MagicAction.charges_reason_for(_rogue, _wand, 4)).is_equal(Action.INVALID_CHOICE)
	_rogue.quantities[_wand.id] = 1
	assert_str(MagicAction.charges_reason_for(_rogue, _wand, 2)).is_equal(Action.NO_USES_LEFT)
	var ready := ReadyAction.new(_rogue, MagicAction.ID, ReadyAction.APPEARS, null, &"", 2)
	assert_str(ready.validate(_state)).is_equal(Action.NO_USES_LEFT)
