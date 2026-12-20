## Sorts mineurs à jet d'attaque (SRD « Cantrips », « Attack Rolls ») :
## Trait de feu, Rayon de givre, Poigne électrique. Ils se lancent à
## volonté, sans emplacement. Le jet d'attaque de sort : d20 + Charisme +
## maîtrise (« Spell attack modifier »), avec les règles d'une attaque
## (avantage, désavantage, abri, critique), sans les capacités qui demandent
## une arme. Une touche fait ce que dit le sort : vitesse réduite (Rayon de
## givre), plus d'attaque d'opportunité (Poigne électrique).
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _sorcerer: Combatant


## Ensorceleur (joue en premier) en (0, 2), Guerrier en (0, 0), un gobelin
## (CA 15) à 40 PV.
func _fight(goblin_cell: Vector2i = Vector2i(6, 2)) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var goblins: Array[Vector2i] = [goblin_cell]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.sorcerer_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(30, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([2, 20, 2]))
	_fighter = _state.combatants[0]
	_sorcerer = _state.combatants[1]
	assert_object(_state.active()).is_same(_sorcerer)
	_goblin().definition.max_hp = 40
	_goblin().hp = 40


func _goblin() -> Combatant:
	return _state.combatants[2]


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_sorcerer):
		if known.id == id:
			return known
	return null


func _cast(id: StringName, target: Combatant) -> CastSpellAction:
	var targets: Array[Combatant] = [target]
	return CastSpellAction.new(_sorcerer, _spell(id), targets)


func _attack(events: Array[CombatEvent]) -> AttackResult:
	var rolled := _events_of(events, AttackRolledEvent)
	assert_int(rolled.size()).is_equal(1)
	return (rolled[0] as AttackRolledEvent).result


func test_the_sorcerer_knows_three_cantrips_before_magic_missile() -> void:
	_fight()
	var ids: Array[StringName] = []
	for known in CastSpellAction.spells_of(_sorcerer):
		ids.append(known.id)
	assert_array(ids).contains_exactly(
		[
			&"fire_bolt",
			&"ray_of_frost",
			&"shocking_grasp",
			&"magic_missile",
			&"burning_hands",
			&"thunderwave",
			&"shield"
		]
	)
	for id: StringName in [&"fire_bolt", &"ray_of_frost", &"shocking_grasp"]:
		assert_bool(_spell(id).is_cantrip()).is_true()
		assert_int(CastSpellAction.targets_for(_spell(id))).is_equal(1)


## « Spell attack modifier = your spellcasting ability modifier + your
## Proficiency Bonus » : Charisme 15 (+2), maîtrise +2.
func test_the_spell_attack_bonus_is_charisma_and_proficiency() -> void:
	_fight()
	var weapon := _spell(&"fire_bolt").as_weapon()
	assert_int(_sorcerer.attack_bonus(weapon)).is_equal(4)
	var parts := _sorcerer.attack_bonus_parts(weapon)
	assert_int(parts[0].ability).is_equal(Abilities.Ability.CHARISMA)
	assert_int(parts[1].source).is_equal(BonusPart.Source.PROFICIENCY)
	assert_int(_sorcerer.damage_modifier(weapon)).is_equal(0)


func test_fire_bolt_hits_without_spending_a_slot() -> void:
	_fight()
	# 11 + 4 = 15 contre CA 15 : touché ; 1d10 : 7.
	var result := _attack(_run(_cast(&"fire_bolt", _goblin()), [11, 7]))
	assert_bool(result.hit).is_true()
	assert_bool(result.ranged).is_true()
	assert_int(result.total()).is_equal(15)
	assert_int(result.damage).is_equal(7)
	assert_int(result.damage_type).is_equal(DamageType.Type.FIRE)
	assert_object(result.weapon.spell).is_same(_spell(&"fire_bolt"))
	assert_int(_goblin().hp).is_equal(33)
	assert_bool(_state.action_used).is_true()
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(2)


func test_a_miss_deals_no_damage() -> void:
	_fight()
	var result := _attack(_run(_cast(&"fire_bolt", _goblin()), [10]))
	assert_bool(result.hit).is_false()
	assert_int(_goblin().hp).is_equal(40)


## Coup critique : les dés du sort sont doublés.
func test_a_critical_hit_doubles_the_spell_dice() -> void:
	_fight()
	var result := _attack(_run(_cast(&"fire_bolt", _goblin()), [20, 3, 9]))
	assert_bool(result.critical).is_true()
	assert_int(result.damage).is_equal(12)


func test_cantrips_need_no_slot() -> void:
	_fight()
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	assert_str(_cast(&"fire_bolt", _goblin()).validate(_state)).is_empty()


## « Ranged Attacks in Close Combat » : un ennemi au contact donne le
## désavantage à une attaque de sort à distance.
func test_a_ranged_spell_attack_next_to_an_enemy_has_disadvantage() -> void:
	_fight(Vector2i(1, 2))
	var result := _attack(_run(_cast(&"fire_bolt", _goblin()), [18, 2]))
	assert_int(result.roll.mode).is_equal(Dice.RollMode.DISADVANTAGE)
	assert_array(result.advantage.disadvantages).contains([AdvantageResolver.ENEMY_NEARBY])
	assert_bool(result.hit).is_false()


func test_the_target_must_be_another_creature_seen_in_range() -> void:
	_fight(Vector2i(14, 2))
	# 14 cases : 70 ft, plus que les 60 ft de Rayon de givre.
	assert_str(_cast(&"ray_of_frost", _goblin()).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	assert_str(_cast(&"fire_bolt", _goblin()).validate(_state)).is_empty()
	assert_str(_cast(&"fire_bolt", _sorcerer).validate(_state)).is_equal(Action.NO_TARGET)
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 15))
	assert_str(_cast(&"fire_bolt", _goblin()).validate(_state)).is_equal(Action.TARGET_NOT_VISIBLE)


## Les capacités qui demandent une arme ne s'ajoutent pas à un sort.
func test_weapon_features_do_not_apply_to_spells() -> void:
	_fight()
	var rogue := Fixtures.rogue_lvl1()
	var sneak := Combatant.new(rogue, Combatant.Side.PLAYER, Vector2i(0, 4))
	var weapon := _spell(&"fire_bolt").as_weapon()
	var mode := Dice.RollMode.ADVANTAGE
	assert_dict(Features.extra_damage_dice(_state, sneak, _goblin(), weapon, mode)).is_empty()
	assert_dict(Features.extra_damage_dice(_state, sneak, _goblin(), Fixtures.shortbow(), mode)).is_not_empty()
	var fighter_weapon := _spell(&"shocking_grasp").as_weapon()
	assert_int(Features.weapon_die_floor(_fighter, fighter_weapon, false)).is_equal(1)


func test_ray_of_frost_slows_until_the_casters_next_turn() -> void:
	_fight()
	var events := _run(_cast(&"ray_of_frost", _goblin()), [15, 5])
	assert_int(_goblin().hp).is_equal(35)
	var slowed := Effects.effect_on(_state, _goblin(), Effect.SLOWED)
	assert_object(slowed).is_not_null()
	assert_object(slowed.source).is_same(_sorcerer)
	assert_bool(_has_event(events, EffectAppliedEvent)).is_true()
	_end_turns_until_next(_sorcerer)
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.SLOWED)).is_false()


func test_shocking_grasp_is_a_melee_spell_attack_at_touch_range() -> void:
	_fight(Vector2i(2, 2))
	assert_str(_cast(&"shocking_grasp", _goblin()).validate(_state)).is_equal(Action.TARGET_OUT_OF_REACH)
	_fight(Vector2i(1, 2))
	var result := _attack(_run(_cast(&"shocking_grasp", _goblin()), [15, 6]))
	assert_bool(result.ranged).is_false()
	assert_int(result.damage_type).is_equal(DamageType.Type.LIGHTNING)
	assert_int(_goblin().hp).is_equal(34)


## « it can't make Opportunity Attacks until the start of its next turn ».
func test_a_shocked_enemy_makes_no_opportunity_attack() -> void:
	_fight(Vector2i(1, 2))
	var path: Array[Vector2i] = [Vector2i(0, 3), Vector2i(0, 4)]
	assert_array(OpportunityAttacks.opportunity_attackers(_state, _sorcerer, path)).contains_exactly([_goblin()])
	_run(_cast(&"shocking_grasp", _goblin()), [15, 6])
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.SHOCKED)).is_true()
	assert_array(OpportunityAttacks.opportunity_attackers(_state, _sorcerer, path)).is_empty()
	assert_dict(OpportunityAttacks.threat_cells(_state, _sorcerer)).is_empty()
	# Le choc cesse au début du tour du gobelin.
	_end_turns_until(_goblin())
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.SHOCKED)).is_false()


## Préparer un sort mineur : la Concentration garde le sort, sans
## emplacement ; « à portée » est celle du sort.
func test_a_readied_cantrip_needs_no_slot_and_uses_the_spell_range() -> void:
	_fight(Vector2i(20, 2))
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	var spell := _spell(&"fire_bolt")
	assert_array(ReadyAction.ready_spells(_state, _sorcerer)).contains([spell])
	assert_array(ReadyAction.available_responses(_state, _sorcerer)).contains([CastSpellAction.ID])
	var ready := ReadyAction.new(_sorcerer, CastSpellAction.ID, ReadyAction.IN_RANGE, null, &"", 0, spell)
	var events := _run(ready)
	assert_bool(_has_event(events, SpellSlotSpentEvent)).is_false()
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.CONCENTRATING)).is_true()
	var plan := Ready.readied_plan(_state, _sorcerer)
	assert_object(plan.range_weapon().spell).is_same(spell)
	assert_int(plan.range_weapon().range_long_feet).is_equal(120)


func test_a_readied_cantrip_is_released_as_a_readied_attack() -> void:
	_fight()
	var spell := _spell(&"fire_bolt")
	_run(ReadyAction.new(_sorcerer, CastSpellAction.ID, ReadyAction.ADJACENT, null, &"", 0, spell))
	var plan := Ready.readied_plan(_state, _sorcerer)
	var targets: Array[Combatant] = [_goblin()]
	var release := plan.release_spell(targets)
	assert_bool(plan.accepts(release, _goblin())).is_true()
	assert_str(release.validate(_state)).is_empty()
	var result := _attack(release.execute(_state, _dice([15, 4])))
	assert_bool(result.readied).is_true()
	assert_int(_goblin().hp).is_equal(36)
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.CONCENTRATING)).is_false()


func test_a_cantrip_is_recorded_and_read_back() -> void:
	_fight()
	var cast := CombatRecord.action_from_dict(_state, _sorcerer, _cast(&"ray_of_frost", _goblin()).to_dict())
	assert_object((cast as CastSpellAction).spell).is_same(_spell(&"ray_of_frost"))
	assert_array((cast as CastSpellAction).targets).contains_exactly([_goblin()])
