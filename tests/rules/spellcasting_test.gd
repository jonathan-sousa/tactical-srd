## Lancer un sort avec un emplacement (SRD « Spellcasting », « Casting
## Spells ») : l'Ensorceleur de niveau 1 a deux emplacements de niveau 1,
## « You regain all expended spell slots when you finish a Long Rest ».
## Composantes : verbale, un lanceur caché se révèle (SRD « Hide ») ;
## somatique, il faut une main libre. Préparer un sort dépense l'emplacement
## au moment de préparer (SRD « Ready »).
extends "res://tests/helpers/rules_suite.gd"

var _fighter: Combatant
var _sorcerer: Combatant
var _spell: SpellDef


## Ensorceleur (joue en premier) en (0, 2), Guerrier en (0, 0), un gobelin à
## 40 PV.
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
	_spell = CastSpellAction.spells_of(_sorcerer)[3]
	_goblin().definition.max_hp = 40
	_goblin().hp = 40


func _goblin() -> Combatant:
	return _state.combatants[2]


func _darts(target: Combatant, count: int = 3) -> Array[Combatant]:
	var targets: Array[Combatant] = []
	for i in count:
		targets.append(target)
	return targets


func _cast(targets: Array[Combatant]) -> CastSpellAction:
	return CastSpellAction.new(_sorcerer, _spell, targets)


func _ready_spell() -> ReadyAction:
	return ReadyAction.new(_sorcerer, CastSpellAction.ID, ReadyAction.ADJACENT, null, &"", 0, _spell)


func _event(events: Array[CombatEvent], type: Script) -> CombatEvent:
	for event in events:
		if is_instance_of(event, type):
			return event
	return null


func test_the_sorcerer_knows_magic_missile_with_two_slots() -> void:
	_fight()
	assert_str(_spell.id).is_equal(&"magic_missile")
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_int(CastSpellAction.targets_for(_spell)).is_equal(3)
	assert_array(CastSpellAction.spells_of(_fighter)).is_empty()


func test_casting_spends_a_slot_and_the_action() -> void:
	_fight()
	# Fléchettes : 1d4 + 1 chacune, 1, 2, 3 : 2 + 3 + 4 = 9.
	var events := _run(_cast(_darts(_goblin())), [1, 2, 3])
	assert_bool(_state.action_used).is_true()
	assert_int(_goblin().hp).is_equal(31)
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(1)
	var missile := _event(events, MagicMissileCastEvent) as MagicMissileCastEvent
	assert_object(missile.item).is_null()
	assert_object(missile.spell).is_same(_spell)
	assert_int(missile.slots_left).is_equal(1)
	assert_array(missile.dart_damage).contains_exactly([2, 3, 4])
	assert_bool(missile.readied).is_false()


func test_without_a_slot_the_spell_is_refused() -> void:
	_fight()
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	assert_str(_cast(_darts(_goblin())).validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_one_target_per_dart_and_only_a_prepared_spell() -> void:
	_fight()
	assert_str(_cast(_darts(_goblin(), 2)).validate(_state)).is_equal(Action.INVALID_CHOICE)
	assert_str(_cast(_darts(_goblin(), 4)).validate(_state)).is_equal(Action.INVALID_CHOICE)
	var unknown := Fixtures.magic_missile()
	assert_str(CastSpellAction.new(_sorcerer, unknown, _darts(_goblin())).validate(_state)).is_equal(
		Action.INVALID_CHOICE
	)
	# Le Guerrier n'a pas l'Incantation.
	_end_turns_until(_fighter)
	assert_str(CastSpellAction.new(_fighter, _spell, _darts(_goblin())).validate(_state)).is_equal(
		Action.INVALID_CHOICE
	)


func test_the_targets_must_be_seen_and_in_range() -> void:
	_fight(Vector2i(28, 2))
	# 28 cases de 5 ft : 140 ft, plus que les 120 ft du sort.
	assert_str(_cast(_darts(_goblin())).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)


## « a spellcaster must have a hand free to perform these gestures » : la
## dague dans une main, un second objet dans l'autre, plus de main libre.
func test_the_somatic_component_needs_a_free_hand() -> void:
	_fight()
	assert_int(Grappling.free_hands(_state, _sorcerer)).is_equal(1)
	_sorcerer.held.append(_sorcerer.items[0])
	assert_str(_cast(_darts(_goblin())).validate(_state)).is_equal(Action.NO_FREE_HAND)


## « you cast a spell with a Verbal component » : le lanceur sort de sa
## cachette.
func test_the_verbal_component_reveals_a_hidden_caster() -> void:
	_fight()
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _sorcerer, _sorcerer, Effect.Expiry.UNTIL_REMOVED, 15))
	var events := _run(_cast(_darts(_goblin())), [1, 1, 1])
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.HIDDEN)).is_false()
	var revealed := _event(events, CombatantRevealedEvent) as CombatantRevealedEvent
	assert_object(revealed).is_not_null()
	assert_str(revealed.reason).is_equal(CombatantRevealedEvent.CAST)


func test_readying_a_spell_spends_its_slot_and_concentrates() -> void:
	_fight()
	assert_array(ReadyAction.available_responses(_state, _sorcerer)).contains([CastSpellAction.ID])
	var events := _run(_ready_spell())
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(1)
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.CONCENTRATING)).is_true()
	var spent := _event(events, SpellSlotSpentEvent) as SpellSlotSpentEvent
	assert_object(spent.spell).is_same(_spell)
	assert_int(spent.slots_left).is_equal(1)
	var plan := Ready.readied_plan(_state, _sorcerer)
	assert_object(plan.spell).is_same(_spell)
	assert_bool(plan.is_spell()).is_true()
	assert_array(plan.responses(_state, _goblin())).is_empty()


func test_the_readied_spell_is_released_without_a_new_slot() -> void:
	_fight()
	_run(_ready_spell())
	var plan := Ready.readied_plan(_state, _sorcerer)
	var release := plan.release_spell(_darts(_goblin()))
	assert_bool(plan.accepts(release, _goblin())).is_true()
	# Même sans emplacement libre : il a été dépensé en préparant.
	_sorcerer.spend_use(Feature.SPELLCASTING)
	assert_str(release.validate(_state)).is_empty()
	var events := release.execute(_state, _dice([4, 4, 4]))
	assert_int(_goblin().hp).is_equal(40 - 15)
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(0)
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.CONCENTRATING)).is_false()
	assert_bool((_event(events, MagicMissileCastEvent) as MagicMissileCastEvent).readied).is_true()


## « If your Concentration is broken, the spell dissipates » : l'emplacement
## reste dépensé.
func test_lost_concentration_loses_the_slot() -> void:
	_fight()
	_run(_ready_spell())
	# 7 dégâts : DD 10. Constitution 14 (+2) et maîtrise (+2) : 1 + 4 = 5, raté.
	_state.current_dice = _dice([1])
	HitPoints.apply_damage(_state, _sorcerer, 7, DamageType.Type.SLASHING)
	assert_object(Ready.readied_plan(_state, _sorcerer)).is_null()
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(1)


## Sans emplacement, Projectile magique ne se prépare plus ; les sorts
## mineurs, si (voir cantrips_test.gd).
func test_readying_needs_a_slot() -> void:
	_fight()
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	assert_array(ReadyAction.ready_spells(_state, _sorcerer)).not_contains([_spell])
	assert_str(_ready_spell().validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_a_long_rest_restores_every_slot() -> void:
	var sorcerer := Fixtures.sorcerer_lvl1()
	var member := PartyMember.fresh(sorcerer)
	member.resources[Feature.SPELLCASTING] = 0
	var result := LongRest.take(member, sorcerer, _dice([]))
	assert_int(member.resources[Feature.SPELLCASTING]).is_equal(2)
	assert_object(result.regained[0]).is_same(sorcerer.feature(Feature.SPELLCASTING))


func test_casting_and_readying_are_recorded_and_read_back() -> void:
	_fight()
	var cast := CombatRecord.action_from_dict(_state, _sorcerer, _cast(_darts(_goblin())).to_dict())
	assert_object(cast).is_instanceof(CastSpellAction)
	assert_object((cast as CastSpellAction).spell).is_same(_spell)
	assert_array((cast as CastSpellAction).targets).contains_exactly(_darts(_goblin()))
	var ready := CombatRecord.action_from_dict(_state, _sorcerer, _ready_spell().to_dict()) as ReadyAction
	assert_str(ready.response).is_equal(CastSpellAction.ID)
	assert_object(ready.spell).is_same(_spell)
	# Un sort que le lanceur ne connaît pas ne se relit pas.
	var unknown := {"type": CastSpellAction.RECORD, "spell": "fireball", "targets": []}
	assert_object(CombatRecord.action_from_dict(_state, _sorcerer, unknown)).is_null()
