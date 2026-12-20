## Sorts offensifs de Thorgrim : Flamme sacrée (SaveSpells : sort mineur,
## 60 ft, sauvegarde de Dextérité sans abri, 1d8 radiants, rien sur une
## réussite) et Éclair traçant (attaque de sort à distance, 120 ft, 4d6
## radiants ; la prochaine attaque contre la cible a l'avantage, avant la fin
## du prochain tour du lanceur). DD des sorts de Thorgrim : 8 + 3 + 2 = 13 ;
## attaque de sort : +5. Gobelin de base : CA 15, Dextérité +2.
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _cleric: Combatant
var _goblin: Combatant


## Thorgrim (joue en premier) en (1, 2), Guerrier en `fighter_cell`, un
## gobelin (40 PV) en `goblin_cell`. Le Guerrier joue juste après lui.
func _fight(goblin_cell: Vector2i = Vector2i(5, 2), fighter_cell: Vector2i = Vector2i(1, 5)) -> void:
	var starts: Array[Vector2i] = [fighter_cell, Vector2i(1, 2)]
	var goblins: Array[Vector2i] = [goblin_cell]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.thorgrim_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(30, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([10, 20, 2]))
	_fighter = _state.combatants[0]
	_cleric = _state.combatants[1]
	_goblin = _state.combatants[2]
	_goblin.definition.max_hp = 40
	_goblin.hp = 40
	assert_object(_state.active()).is_same(_cleric)


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_cleric):
		if known.id == id:
			return known
	return null


func _cast(id: StringName) -> CastSpellAction:
	var targets: Array[Combatant] = [_goblin]
	return CastSpellAction.new(_cleric, _spell(id), targets)


# --- Flamme sacrée ---------------------------------------------------------------


func test_sacred_flame_deals_one_d8_radiant_on_a_failed_save() -> void:
	_fight()
	# Sauvegarde : 5 + 2 = 7 contre DD 13, ratée ; 1d8 : 6.
	var events := _run(_cast(&"sacred_flame"), [5, 6])
	var save := _events_of(events, SavingThrowRolledEvent)[0] as SavingThrowRolledEvent
	assert_int(save.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(save.dc).is_equal(13)
	assert_bool(save.success).is_false()
	assert_int(_goblin.hp).is_equal(34)
	assert_int((_events_of(events, SpellDamageRolledEvent)[0] as SpellDamageRolledEvent).total).is_equal(6)


func test_sacred_flame_does_nothing_on_a_successful_save() -> void:
	_fight()
	# 11 + 2 = 13 : réussie, et aucun dé de dégâts.
	var events := _run(_cast(&"sacred_flame"), [11])
	assert_int(_goblin.hp).is_equal(40)
	assert_bool(_has_event(events, SpellDamageRolledEvent)).is_false()


func test_sacred_flame_ignores_cover() -> void:
	# Le Guerrier entre les deux : un abri partiel pour une zone, pas ici.
	_fight(Vector2i(5, 2), Vector2i(3, 2))
	var events := _run(_cast(&"sacred_flame"), [11])
	var save := _events_of(events, SavingThrowRolledEvent)[0] as SavingThrowRolledEvent
	assert_int(save.cover).is_equal(0)
	assert_bool(save.success).is_true()


func test_sacred_flame_reaches_sixty_feet_and_spends_no_slot() -> void:
	_fight(Vector2i(13, 2))
	assert_str(_cast(&"sacred_flame").validate(_state)).is_empty()
	_fight(Vector2i(14, 2))
	assert_str(_cast(&"sacred_flame").validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	_fight()
	_run(_cast(&"sacred_flame"), [11])
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(2)


func test_sacred_flame_needs_to_see_the_target() -> void:
	_fight()
	assert_str(CastSpellAction.validate_target(_state, _cleric, _spell(&"sacred_flame"), _cleric)).is_equal(
		Action.NO_TARGET
	)
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin, _goblin, Effect.Expiry.UNTIL_REMOVED))
	assert_str(_cast(&"sacred_flame").validate(_state)).is_equal(Action.TARGET_NOT_VISIBLE)


func test_sacred_flame_is_not_readied() -> void:
	assert_bool(ReadyAction.can_ready(Fixtures.sacred_flame())).is_false()


func test_the_preview_gives_the_chance_to_fail() -> void:
	_fight()
	# Rate sur 1 à 10 (10 + 2 = 12 < 13) : 50 %.
	assert_float(SaveSpells.fail_chance(_state, _cleric, _spell(&"sacred_flame"), _goblin)).is_equal_approx(0.5, 0.001)


# --- Éclair traçant ---------------------------------------------------------------


func test_guiding_bolt_deals_four_d6_and_spends_a_slot() -> void:
	_fight()
	# 12 + 5 = 17 contre CA 15 : touché ; 4d6 : 1 + 2 + 3 + 4.
	var events := _run(_cast(&"guiding_bolt"), [12, 1, 2, 3, 4])
	var result := (_events_of(events, AttackRolledEvent)[0] as AttackRolledEvent).result
	assert_bool(result.hit).is_true()
	assert_int(_goblin.hp).is_equal(30)
	assert_int(_cleric.uses_left(Feature.SPELLCASTING)).is_equal(1)
	assert_bool(Effects.has_effect(_state, _goblin, Effect.GUIDED)).is_true()


func test_a_miss_leaves_the_target_unlit() -> void:
	_fight()
	_run(_cast(&"guiding_bolt"), [5])
	assert_bool(Effects.has_effect(_state, _goblin, Effect.GUIDED)).is_false()


func test_the_next_attack_against_the_lit_target_has_advantage_whoever_makes_it() -> void:
	_fight(Vector2i(2, 5))
	_run(_cast(&"guiding_bolt"), [12, 1, 2, 3, 4])
	_end_turns_until(_fighter)
	var weapon := _fighter.definition.weapon_by_id(&"greatsword")
	var advantage := AdvantageResolver.for_attack(_state, _fighter, _goblin, weapon)
	assert_array(advantage.advantages).contains([AdvantageResolver.TARGET_GUIDED])
	# Deux d20 (avantage), puis les dégâts : 2d6.
	_run(AttackAction.new(_fighter, _goblin, weapon), [3, 15, 1, 1])
	assert_bool(Effects.has_effect(_state, _goblin, Effect.GUIDED)).is_false()
	assert_array(AdvantageResolver.for_attack(_state, _fighter, _goblin, weapon).advantages).not_contains(
		[AdvantageResolver.TARGET_GUIDED]
	)


func test_the_light_fades_at_the_end_of_the_casters_next_turn() -> void:
	_fight()
	_run(_cast(&"guiding_bolt"), [12, 1, 2, 3, 4])
	# Le tour de Thorgrim finit : la lumière tient encore jusqu'à la fin du
	# suivant.
	_end_turns_until_next(_cleric)
	assert_bool(Effects.has_effect(_state, _goblin, Effect.GUIDED)).is_true()
	_run(EndTurnAction.new(_cleric))
	assert_bool(Effects.has_effect(_state, _goblin, Effect.GUIDED)).is_false()
