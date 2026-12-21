## Sorts de soins du Clerc (HealingSpells) : Soins (au contact, 2d8 +
## Sagesse), Mot de guérison (action bonus, 60 ft, 2d4 + Sagesse),
## Épargner les mourants (sort mineur, 15 ft, stabilise). Sagesse de
## Thorgrim : 17, soit +3. Un seul emplacement de sort par tour (SRD « One
## Spell with a Spell Slot per Turn »). Thorgrim lance aussi Soins une fois
## sans emplacement (Magic Initiate) : sauf dans les tests de ce don, cet
## usage est déjà pris.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _cleric: Combatant


## Thorgrim (joue en premier) en (1, 2), Guerrier en `fighter_cell`, un
## gobelin loin. `free_cast` : l'usage de Magic Initiate reste.
func _fight(fighter_cell: Vector2i = Vector2i(1, 1), free_cast: bool = false) -> void:
	var starts: Array[Vector2i] = [fighter_cell, Vector2i(1, 2)]
	var goblins: Array[Vector2i] = [Vector2i(28, 7)]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.thorgrim_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(30, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([2, 20, 2]))
	_fighter = _state.combatants[0]
	_cleric = _state.combatants[1]
	assert_object(_state.active()).is_same(_cleric)
	if not free_cast:
		_cleric.spend_use(Feature.MAGIC_INITIATE_CLERIC)


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_cleric):
		if known.id == id:
			return known
	return null


func _cast(id: StringName, target: Combatant) -> CastSpellAction:
	var targets: Array[Combatant] = [target]
	return CastSpellAction.new(_cleric, _spell(id), targets)


## Le Guerrier tombe à 0 PV : mourant, à terre, `failures` échecs aux jets
## contre la mort.
func _down_fighter(failures: int = 0) -> void:
	_fighter.hp = 0
	_fighter.death_save_failures = failures
	Effects.add_effect(_state, Effect.new(Effect.PRONE, _fighter, _fighter, Effect.Expiry.UNTIL_REMOVED))


# --- Soins -------------------------------------------------------------------


func test_the_cleric_knows_two_cantrips_and_four_level_one_spells() -> void:
	_fight()
	var ids: Array[StringName] = []
	for spell in CastSpellAction.spells_of(_cleric):
		ids.append(spell.id)
	assert_array(ids).contains_exactly(
		[&"spare_the_dying", &"sacred_flame", &"cure_wounds", &"healing_word", &"guiding_bolt", &"bless"]
	)


## Plus d'ennemi debout, le Guerrier mourant : le sort qui le relève finit
## le combat (sans cela, le groupe jouerait ses tours sans fin).
func test_healing_the_last_dying_after_the_fight_ends_it() -> void:
	_fight()
	_down_fighter()
	var goblin := _state.combatants[2]
	goblin.hp = 0
	goblin.dead = true
	_state.check_end()
	assert_bool(_state.aftermath).is_true()
	_run(_cast(&"healing_word", _fighter), [2, 3])
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


func test_cure_wounds_heals_two_d8_plus_wisdom_and_spends_a_slot() -> void:
	_fight()
	_fighter.hp = 1
	var events := _run(_cast(&"cure_wounds", _fighter), [3, 4])
	var healed := _events_of(events, SpellHealedEvent)[0] as SpellHealedEvent
	assert_int(healed.amount).is_equal(10)
	assert_int(healed.roll.total).is_equal(10)
	assert_int(_fighter.hp).is_equal(11)
	assert_int(healed.hp_after).is_equal(11)
	assert_object(healed.target).is_same(_fighter)
	assert_int(healed.slots_left).is_equal(1)
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(1)
	assert_bool(_state.action_used).is_true()
	assert_bool(_state.bonus_action_used).is_false()


func test_healing_never_goes_past_the_maximum() -> void:
	_fight()
	_fighter.hp = 10
	var events := _run(_cast(&"cure_wounds", _fighter), [8, 8])
	var healed := _events_of(events, SpellHealedEvent)[0] as SpellHealedEvent
	assert_int(healed.roll.total).is_equal(19)
	assert_int(healed.amount).is_equal(2)
	assert_int(_fighter.hp).is_equal(12)


func test_cure_wounds_needs_a_touch() -> void:
	_fight(Vector2i(3, 2))
	_fighter.hp = 1
	assert_str(_cast(&"cure_wounds", _fighter).validate(_state)).is_equal(Action.TARGET_OUT_OF_REACH)


func test_the_cleric_can_cure_their_own_wounds() -> void:
	_fight()
	_cleric.hp = 2
	_run(_cast(&"cure_wounds", _cleric), [1, 1])
	assert_int(_cleric.hp).is_equal(7)


func test_a_healing_spell_can_target_an_enemy() -> void:
	_fight()
	var goblin := _state.combatants[2]
	goblin.cell = Vector2i(2, 2)
	goblin.hp = 1
	assert_str(_cast(&"cure_wounds", goblin).validate(_state)).is_empty()


func test_healing_wakes_a_dying_creature_who_stays_prone() -> void:
	_fight()
	_down_fighter(2)
	_run(_cast(&"cure_wounds", _fighter), [1, 2])
	assert_int(_fighter.hp).is_equal(6)
	assert_bool(_fighter.is_down()).is_false()
	assert_int(_fighter.death_save_failures).is_equal(0)
	assert_bool(Effects.has_effect(_state, _fighter, Effect.PRONE)).is_true()


func test_a_dead_creature_cannot_be_healed() -> void:
	_fight()
	_fighter.hp = 0
	_fighter.dead = true
	assert_str(_cast(&"cure_wounds", _fighter).validate(_state)).is_equal(Action.TARGET_DEAD)


func test_the_average_of_cure_wounds_is_twelve() -> void:
	_fight()
	assert_float(HealingSpells.expected_healing(_cleric, _spell(&"cure_wounds"))).is_equal(12.0)


# --- Mot de guérison ---------------------------------------------------------


func test_healing_word_is_a_bonus_action_at_sixty_feet() -> void:
	_fight(Vector2i(13, 2))
	_fighter.hp = 1
	var cast := _cast(&"healing_word", _fighter)
	assert_int(cast.cost(_state)).is_equal(Action.Cost.BONUS_ACTION)
	var events := _run(cast, [2, 3])
	assert_int((_events_of(events, SpellHealedEvent)[0] as SpellHealedEvent).amount).is_equal(8)
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()


func test_healing_word_reaches_no_farther_than_sixty_feet() -> void:
	_fight(Vector2i(14, 2))
	_fighter.hp = 1
	assert_str(_cast(&"healing_word", _fighter).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)


func test_healing_word_needs_the_bonus_action() -> void:
	_fight()
	_fighter.hp = 1
	_state.bonus_action_used = true
	assert_str(_cast(&"healing_word", _fighter).validate(_state)).is_equal(Action.BONUS_ACTION_ALREADY_USED)


func test_healing_word_needs_no_free_hand() -> void:
	_fight()
	assert_bool(_spell(&"healing_word").somatic).is_false()


# --- Un emplacement par tour -------------------------------------------------


func test_only_one_spell_slot_per_turn() -> void:
	_fight()
	_fighter.hp = 1
	_run(_cast(&"healing_word", _fighter), [1, 1])
	assert_str(_cast(&"cure_wounds", _fighter).validate(_state)).is_equal(Action.SPELL_SLOT_ALREADY_USED)


func test_a_cantrip_still_follows_a_spell_slot() -> void:
	_fight()
	_down_fighter()
	var stranger := _state.combatants[2]
	stranger.cell = Vector2i(2, 2)
	_run(_cast(&"healing_word", _fighter), [1, 1])
	# Tombé ensuite : jusque-là, il tenait le combat ouvert.
	stranger.hp = 0
	assert_str(_cast(&"spare_the_dying", stranger).validate(_state)).is_empty()


func test_the_slot_comes_back_on_the_next_turn() -> void:
	_fight()
	_fighter.hp = 1
	_run(_cast(&"healing_word", _fighter), [1, 1])
	_end_turns_until_next(_cleric)
	assert_str(_cast(&"cure_wounds", _fighter).validate(_state)).is_empty()


# --- Épargner les mourants ---------------------------------------------------


func test_spare_the_dying_stabilizes_without_a_slot() -> void:
	_fight(Vector2i(4, 2))
	_down_fighter(2)
	var events := _run(_cast(&"spare_the_dying", _fighter))
	assert_bool(_has_event(events, SpellStabilizedEvent)).is_true()
	assert_bool(_fighter.stable).is_true()
	assert_int(_fighter.death_save_failures).is_equal(0)
	assert_int(_fighter.hp).is_equal(0)
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(2)


func test_spare_the_dying_reaches_fifteen_feet() -> void:
	_fight(Vector2i(5, 2))
	_down_fighter()
	assert_str(_cast(&"spare_the_dying", _fighter).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)


func test_spare_the_dying_needs_a_dying_creature() -> void:
	_fight()
	_fighter.hp = 3
	assert_str(_cast(&"spare_the_dying", _fighter).validate(_state)).is_equal(Action.NOT_DYING)
	_down_fighter()
	_fighter.stable = true
	assert_str(_cast(&"spare_the_dying", _fighter).validate(_state)).is_equal(Action.NOT_DYING)


# --- Préparer, enregistrer ---------------------------------------------------


func test_healing_spells_cannot_be_readied() -> void:
	_fight()
	# Seul Éclair traçant, qui vise un ennemi par un jet d'attaque, se prépare.
	var ids: Array[StringName] = []
	for spell in ReadyAction.ready_spells(_state, _cleric):
		ids.append(spell.id)
	assert_array(ids).contains_exactly([&"guiding_bolt"])


func test_a_healing_spell_is_recorded_and_read_back() -> void:
	_fight()
	var entry := _cast(&"cure_wounds", _fighter).to_dict()
	var read := CastSpellAction.from_dict(_state, _cleric, entry) as CastSpellAction
	assert_object(read.spell).is_same(_spell(&"cure_wounds"))
	assert_object(read.targets[0]).is_same(_fighter)
	assert_dict(entry).not_contains_keys(["direction"])


# --- Magic Initiate (Clerc) --------------------------------------------------


func test_magic_initiate_casts_cure_wounds_once_without_a_slot() -> void:
	_fight(Vector2i(1, 1), true)
	_fighter.hp = 1
	var events := _run(_cast(&"cure_wounds", _fighter), [1, 1])
	var healed := _events_of(events, SpellHealedEvent)[0] as SpellHealedEvent
	assert_str(healed.free_cast.id).is_equal(Feature.MAGIC_INITIATE_CLERIC)
	assert_int(healed.slots_left).is_equal(2)
	assert_int(_cleric.uses_left(Feature.MAGIC_INITIATE_CLERIC)).is_equal(0)
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(2)


func test_the_free_cast_is_not_the_spell_slot_of_the_turn() -> void:
	_fight(Vector2i(1, 1), true)
	_fighter.hp = 1
	_run(_cast(&"healing_word", _fighter), [1, 1])
	assert_str(_cast(&"cure_wounds", _fighter).validate(_state)).is_empty()
	_run(_cast(&"cure_wounds", _fighter), [1, 1])
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(1)


func test_once_the_free_cast_is_used_cure_wounds_takes_a_slot() -> void:
	_fight(Vector2i(1, 1), true)
	_fighter.hp = 1
	_run(_cast(&"cure_wounds", _fighter), [1, 1])
	_state.action_used = false
	var events := _run(_cast(&"cure_wounds", _fighter), [1, 1])
	assert_object((_events_of(events, SpellHealedEvent)[0] as SpellHealedEvent).free_cast).is_null()
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(1)


func test_the_free_cast_only_works_for_its_spell() -> void:
	_fight(Vector2i(1, 1), true)
	_fighter.hp = 1
	var events := _run(_cast(&"healing_word", _fighter), [1, 1])
	assert_object((_events_of(events, SpellHealedEvent)[0] as SpellHealedEvent).free_cast).is_null()
	assert_int(_cleric.uses_left(Feature.MAGIC_INITIATE_CLERIC)).is_equal(1)


func test_a_long_rest_restores_the_free_cast() -> void:
	var thorgrim := Fixtures.thorgrim_lvl1()
	var member := PartyMember.fresh(thorgrim)
	member.resources[Feature.MAGIC_INITIATE_CLERIC] = 0
	LongRest.take(member, thorgrim, _dice([]))
	assert_int(member.resources[Feature.MAGIC_INITIATE_CLERIC]).is_equal(1)
