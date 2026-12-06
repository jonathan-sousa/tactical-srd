## Ramasser n'importe quelle arme (SRD 5.2.1) : « Anyone can wield a weapon,
## but you must have proficiency with it to add your Proficiency Bonus ». La
## propriété de maîtrise ne joue que pour les armes de ses Weapon Mastery,
## Finesse laisse choisir Force ou Dextérité, Lourde donne le désavantage
## sous 13. Une arme trouvée est gardée d'un combat à l'autre.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _rogue: Combatant


## Guerrier complet en (0, 0), Roublard en (0, 2), un gobelin en (6, 0)
## (40 PV). Le Guerrier joue d'abord.
func _fight(goblin_cell: Vector2i = Vector2i(6, 0)) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	var goblins: Array[Vector2i] = [goblin_cell]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 2, 1]))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	_goblin().definition.max_hp = 40
	_goblin().hp = 40


func _goblin() -> Combatant:
	return _state.combatants[2]


## Un Sbire a lancé une dague : elle est au sol, sans propriétaire du groupe.
func _minion_dagger_at(cell: Vector2i) -> WeaponDef:
	var minion := Combatant.new(Fixtures.goblin_minion(), Combatant.Side.ENEMY, Vector2i(11, 7))
	var dagger := minion.weapon_by_id(&"dagger")
	_state.ground.append(GroundItem.new(dagger, cell, minion))
	return dagger


# --- Ramasser ----------------------------------------------------------------


func test_anyone_can_pick_up_a_weapon_that_is_not_on_its_sheet() -> void:
	_fight()
	_fighter.held.clear()
	var dagger := _minion_dagger_at(Vector2i(1, 0))
	assert_int(GroundItems.items_in_reach(_state, _fighter).size()).is_equal(1)
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	assert_object(_fighter.weapon_by_id(&"dagger")).is_same(dagger)
	assert_array(_fighter.held).contains_exactly([dagger])
	assert_int(Inventory.carried(_fighter, dagger)).is_equal(1)
	assert_array(_state.ground).is_empty()
	# La fiche, partagée, ne change pas.
	assert_object(_fighter.definition.weapon_by_id(&"dagger")).is_null()


func test_a_second_dagger_joins_the_first() -> void:
	_fight()
	_fighter.held.clear()
	var dagger := _minion_dagger_at(Vector2i(1, 0))
	_minion_dagger_at(Vector2i(1, 0))
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	_fighter.held.clear()
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	assert_int(Inventory.carried(_fighter, dagger)).is_equal(2)
	assert_int(_fighter.items.count(dagger)).is_equal(1)


func test_a_picked_up_dagger_can_be_thrown() -> void:
	_fight(Vector2i(3, 0))
	_fighter.held.clear()
	var dagger := _minion_dagger_at(Vector2i(1, 0))
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	var attack := AttackAction.new(_fighter, _goblin(), dagger)
	assert_int(Targeting.attack_kind(_fighter, _goblin(), dagger)).is_equal(Targeting.AttackKind.RANGED)
	_run(attack, [15, 2])
	assert_int(Inventory.carried(_fighter, dagger)).is_equal(0)
	assert_int(GroundItems.items_at(_state, _goblin().cell).size()).is_equal(1)


func test_a_bow_picked_up_without_arrows_cannot_shoot() -> void:
	_fight()
	_fighter.held.clear()
	var archer := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY, Vector2i(11, 7))
	var bow := archer.weapon_by_id(&"shortbow")
	_state.ground.append(GroundItem.new(bow, Vector2i(1, 0), archer))
	_run(InteractAction.pick_up(_fighter, &"shortbow", Vector2i(1, 0)))
	assert_int(Inventory.carried(_fighter, bow)).is_equal(1)
	assert_str(AttackAction.new(_fighter, _goblin(), bow).validate(_state)).is_equal(Action.NO_AMMUNITION)


func test_available_weapons_are_carried_or_within_reach_with_ammunition() -> void:
	_fight()
	var greatsword := _fighter.weapon_by_id(&"greatsword")
	assert_bool(AttackAction.is_weapon_available(_state, _fighter, greatsword)).is_true()
	assert_bool(AttackAction.is_weapon_available(_state, _fighter, WeaponDef.unarmed_strike())).is_true()
	# L'épée lâchée, au sol hors de portée de main, puis à portée.
	Inventory.release(_fighter, greatsword)
	_state.ground.append(GroundItem.new(greatsword, Vector2i(5, 5), _fighter))
	assert_bool(AttackAction.is_weapon_available(_state, _fighter, greatsword)).is_false()
	_state.ground[0].cell = Vector2i(1, 0)
	assert_bool(AttackAction.is_weapon_available(_state, _fighter, greatsword)).is_true()
	# Un arc ramassé sans flèches.
	var archer := Combatant.new(Fixtures.goblin_warrior(), Combatant.Side.ENEMY, Vector2i(11, 7))
	var bow := archer.weapon_by_id(&"shortbow")
	_state.ground.append(GroundItem.new(bow, Vector2i(1, 1), archer))
	_fighter.held.clear()
	_run(InteractAction.pick_up(_fighter, &"shortbow", Vector2i(1, 1)))
	assert_bool(AttackAction.is_weapon_available(_state, _fighter, _fighter.weapon_by_id(&"shortbow"))).is_false()


# --- Maîtrise, Finesse, Lourde ------------------------------------------------


func test_fighter_is_proficient_with_a_dagger_but_has_not_its_mastery() -> void:
	_fight()
	var dagger := Fixtures.dagger()
	assert_bool(_fighter.definition.is_proficient(dagger)).is_true()
	assert_bool(_fighter.definition.masters(dagger)).is_false()
	# Finesse : la Force (+3) plutôt que la Dextérité (+1), plus la maîtrise.
	assert_int(_fighter.attack_bonus(dagger)).is_equal(5)
	assert_int(_fighter.damage_modifier(dagger)).is_equal(3)


func test_finesse_keeps_dexterity_when_it_is_better() -> void:
	_fight()
	assert_int(_rogue.attack_bonus(Fixtures.dagger())).is_equal(5)
	assert_int(_rogue.damage_modifier(Fixtures.dagger())).is_equal(3)


func test_rogue_is_not_proficient_with_a_greatsword() -> void:
	_fight()
	var greatsword := Fixtures.greatsword()
	assert_bool(_rogue.definition.is_proficient(greatsword)).is_false()
	# Force 8 (-1), sans bonus de maîtrise.
	assert_int(_rogue.attack_bonus(greatsword)).is_equal(-1)


func test_rogue_is_proficient_with_martial_finesse_or_light_weapons() -> void:
	_fight()
	assert_bool(_rogue.definition.is_proficient(Fixtures.scimitar())).is_true()
	assert_bool(_rogue.definition.is_proficient(Fixtures.flail())).is_false()
	assert_bool(_rogue.definition.is_proficient(Fixtures.javelin())).is_true()


func test_fighter_is_proficient_with_a_martial_weapon_off_its_sheet() -> void:
	_fight()
	assert_bool(_fighter.definition.is_proficient(Fixtures.scimitar())).is_true()


func test_a_monster_is_proficient_with_the_weapons_of_its_stat_block() -> void:
	_fight()
	assert_int(_goblin().attack_bonus(_goblin().weapons()[0])).is_equal(4)


func test_a_heavy_weapon_under_strength_13_has_disadvantage() -> void:
	_fight(Vector2i(1, 2))
	var greatsword := _fighter.weapon_by_id(&"greatsword")
	var rogue_attack := AdvantageResolver.for_attack(_state, _rogue, _goblin(), greatsword)
	assert_array(rogue_attack.disadvantages).contains([AdvantageResolver.HEAVY_WEAPON])
	var fighter_attack := AdvantageResolver.for_attack(_state, _fighter, _goblin(), greatsword)
	assert_array(fighter_attack.disadvantages).not_contains([AdvantageResolver.HEAVY_WEAPON])


func test_rogue_can_wield_the_greatsword_of_a_fallen_fighter() -> void:
	_fight(Vector2i(1, 2))
	var greatsword := _fighter.weapon_by_id(&"greatsword")
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	_end_turns_until(_rogue)
	_rogue.cell = Vector2i(1, 1)
	_rogue.held.clear()
	_run(InteractAction.pick_up(_rogue, &"greatsword", Vector2i(0, 0)))
	assert_object(_rogue.weapon_by_id(&"greatsword")).is_same(greatsword)
	# Désavantage (Lourde, Force 8) : deux d20, le plus bas compte.
	var events := _run(AttackAction.new(_rogue, _goblin(), greatsword), [18, 4])
	var attack: AttackRolledEvent = null
	for event in events:
		if event is AttackRolledEvent:
			attack = event
	assert_object(attack).is_not_null()
	assert_int(attack.result.attack_bonus).is_equal(-1)
	assert_bool(attack.result.hit).is_false()


# --- D'un combat à l'autre ------------------------------------------------------


func test_a_found_weapon_is_kept_after_the_fight() -> void:
	_fight()
	_fighter.held.clear()
	_minion_dagger_at(Vector2i(1, 0))
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	var member := PartyMember.of(_fighter)
	assert_dict(member.extra_items).is_equal({&"dagger": 1})


func test_a_found_weapon_thrown_away_is_recovered_after_the_fight() -> void:
	_fight(Vector2i(3, 0))
	_fighter.held.clear()
	var dagger := _minion_dagger_at(Vector2i(1, 0))
	_run(InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0)))
	_run(AttackAction.new(_fighter, _goblin(), dagger), [15, 2])
	assert_dict(PartyMember.of(_fighter).extra_items).is_equal({&"dagger": 1})


func test_an_allys_weapon_goes_back_to_its_owner() -> void:
	_fight(Vector2i(1, 2))
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	_end_turns_until(_rogue)
	_rogue.cell = Vector2i(1, 1)
	_rogue.held.clear()
	_run(InteractAction.pick_up(_rogue, &"greatsword", Vector2i(0, 0)))
	assert_dict(PartyMember.of(_rogue).extra_items).is_empty()


func test_one_more_dagger_for_the_rogue_is_kept_too() -> void:
	_fight()
	_end_turns_until(_rogue)
	_rogue.held.clear()
	_minion_dagger_at(Vector2i(1, 2))
	_run(InteractAction.pick_up(_rogue, &"dagger", Vector2i(1, 2)))
	assert_int(Inventory.carried(_rogue, _rogue.weapon_by_id(&"dagger"))).is_equal(3)
	assert_dict(PartyMember.of(_rogue).extra_items).is_equal({&"dagger": 1})


## Une dague du Roublard ramassée puis relancée par un gobelin reste la
## sienne : il la reprend sans la compter comme trouvée (avant la 1.8.2, il
## gagnait une dague à chaque aller-retour).
func test_the_rogues_dagger_thrown_back_by_a_goblin_is_still_his() -> void:
	_fight(Vector2i(2, 2))
	var dagger := _rogue.weapon_by_id(&"dagger")
	Hands.throw(_state, _rogue, dagger, Vector2i(2, 3), false)
	Hands.perform(_state, _goblin(), HandStep.new(HandStep.Kind.PICK_UP, dagger, Vector2i(2, 3)))
	var goblin_dagger := _goblin().weapon_by_id(&"dagger")
	Hands.throw(_state, _goblin(), goblin_dagger, Vector2i(0, 3), true)
	Hands.perform(_state, _rogue, HandStep.new(HandStep.Kind.PICK_UP, dagger, Vector2i(0, 3)))
	assert_dict(_rogue.found).is_empty()
	assert_dict(PartyMember.of(_rogue).extra_items).is_empty()


func test_a_kept_weapon_is_carried_into_the_next_fight() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.extra_items = {&"dagger": 2}
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	member.apply_to(fighter)
	var dagger := fighter.weapon_by_id(&"dagger")
	assert_object(dagger).is_not_null()
	assert_int(Inventory.carried(fighter, dagger)).is_equal(2)
	assert_array(fighter.held).not_contains([dagger])
	# Toujours à lui après le combat suivant.
	assert_dict(PartyMember.of(fighter).extra_items).is_equal({&"dagger": 2})


func test_a_kept_dagger_adds_to_the_rogues_own() -> void:
	var member := PartyMember.fresh(Fixtures.rogue_lvl1())
	member.extra_items = {&"dagger": 1}
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	member.apply_to(rogue)
	assert_int(Inventory.carried(rogue, rogue.weapon_by_id(&"dagger"))).is_equal(3)
	assert_int(rogue.items.size()).is_equal(3)


func test_kept_weapons_are_saved_and_read_back() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.extra_items = {&"dagger": 1, &"scimitar": 1}
	var read := PartyMember.from_dict(JSON.parse_string(JSON.stringify(member.to_dict())))
	assert_object(read).is_not_null()
	assert_dict(read.extra_items).is_equal({&"dagger": 1, &"scimitar": 1})


func test_older_saves_have_no_kept_weapons() -> void:
	var dict := PartyMember.fresh(Fixtures.fighter_lvl1()).to_dict()
	dict.erase("extra_items")
	assert_dict(PartyMember.from_dict(dict).extra_items).is_empty()


func test_an_unknown_kept_weapon_makes_the_save_invalid() -> void:
	var dict := PartyMember.fresh(Fixtures.fighter_lvl1()).to_dict()
	dict["extra_items"] = {"../../user/evil": 1}
	assert_object(PartyMember.from_dict(dict)).is_null()
	dict["extra_items"] = {"dagger": 0}
	assert_object(PartyMember.from_dict(dict)).is_null()
	dict["extra_items"] = {"dagger": 1.5}
	assert_object(PartyMember.from_dict(dict)).is_null()


func test_items_are_found_by_id_in_the_game_data() -> void:
	var registry := DataRegistry.default()
	assert_str(registry.item(&"dagger").display_name).is_not_empty()
	assert_object(registry.item(&"no_such_weapon")).is_null()
	assert_object(registry.item(&"../characters/fighter_lvl1")).is_null()
	assert_object(registry.item(&"")).is_null()


# --- Enregistrement ------------------------------------------------------------


func test_a_recorded_pick_up_of_a_found_weapon_replays() -> void:
	_fight()
	_fighter.held.clear()
	_minion_dagger_at(Vector2i(1, 0))
	var pick_up := InteractAction.pick_up(_fighter, &"dagger", Vector2i(1, 0))
	var entry := pick_up.to_dict()
	var decoded := CombatRecord.action_from_dict(_state, _fighter, entry)
	assert_object(decoded).is_not_null()
	_run(decoded)
	assert_object(_fighter.weapon_by_id(&"dagger")).is_not_null()
