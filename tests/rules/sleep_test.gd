## Sommeil (SRD « Sleep ») : sphère de 5 ft de rayon à 60 ft, sauvegarde de
## Sagesse contre le DD 12 de Malevir ; ratée, Incapacitated jusqu'à la fin
## du prochain tour de la créature, qui la refait alors ; ratée de nouveau,
## endormie (Unconscious) jusqu'à la fin du sort. Dégâts ou fin de la
## Concentration la réveillent. Malevir (niveau 2) en (1, 3) joue d'abord,
## puis le Guerrier en (5, 2), puis deux gobelins en (5, 3) et (6, 3) : la
## sphère centrée sur l'intersection (6, 3) les prend tous les trois.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")
const POINT := Vector2i(6, 3)

var _malevir: Combatant
var _fighter: Combatant
var _goblins: Array[Combatant] = []


func before_test() -> void:
	_fight([Vector2i(5, 3), Vector2i(6, 3)])


func _fight(goblin_cells: Array[Vector2i]) -> void:
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	var party: Array[CharacterDef] = [LevelTwo.malevir_lvl2(), fighter]
	var starts: Array[Vector2i] = [Vector2i(1, 3), Vector2i(5, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells)
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls := [20, 10]
	for i in goblin_cells.size():
		rolls.append(5 - i)
	_state.start(_dice(rolls))
	_malevir = _state.combatants[0]
	_fighter = _state.combatants[1]
	_goblins.clear()
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			_goblins.append(combatant)
	assert_object(_state.active()).is_same(_malevir)


func _sleep(point: Vector2i = POINT) -> CastSpellAction:
	var spell: SpellDef = null
	for known in CastSpellAction.spells_of(_malevir):
		if known.id == &"sleep":
			spell = known
	return CastSpellAction.centered_on(_malevir, spell, point)


## Malevir lance Sommeil ; le premier gobelin rate (1), le second réussit
## (20).
func _cast_one_drowsy() -> Array[CombatEvent]:
	return _run(_sleep(), [1, 20])


func test_sleep_is_a_level_two_sorcerer_spell() -> void:
	var sheet := load("res://data/characters/malevir_lvl2.tres") as CharacterDef
	var ids: Array[StringName] = []
	for spell in sheet.spells:
		ids.append(spell.id)
	assert_bool(ids.has(&"sleep")).is_true()


## « Each creature of your choice » : les ennemis seulement ; le Guerrier,
## dans la sphère, ne sauvegarde pas.
func test_only_the_enemies_in_the_sphere_save() -> void:
	var events := _cast_one_drowsy()
	var cast := _events_of(events, AreaSpellCastEvent)[0] as AreaSpellCastEvent
	assert_array(cast.targets).contains_exactly(_goblins)
	assert_array(cast.cells).contains_exactly_in_any_order(
		[Vector2i(5, 2), Vector2i(6, 2), Vector2i(5, 3), Vector2i(6, 3)]
	)
	assert_int(cast.dc).is_equal(12)
	var saves := _events_of(events, SavingThrowRolledEvent)
	assert_int(saves.size()).is_equal(2)
	assert_int((saves[0] as SavingThrowRolledEvent).ability).is_equal(Abilities.Ability.WISDOM)
	assert_bool(Effects.has_effect(_state, _goblins[0], Effect.DROWSY)).is_true()
	assert_bool(Effects.has_effect(_state, _goblins[1], Effect.DROWSY)).is_false()
	assert_bool(_goblins[0].reaction_available).is_false()
	assert_bool(_goblins[0].is_down()).is_false()
	assert_bool(Effects.has_effect(_state, _malevir, Effect.CONCENTRATING)).is_true()
	assert_int(_malevir.uses_left(Feature.SPELLCASTING)).is_equal(2)


## « Creatures that don't sleep, such as elves, or that have Immunity to the
## Exhaustion condition automatically succeed on saves against this spell » :
## pas de sauvegarde, et pas de cible.
func test_a_creature_immune_to_exhaustion_is_not_a_target() -> void:
	_goblins[0].definition.condition_immunities = [Conditions.EXHAUSTION]
	var targets := SleepSpell.targets(_state, _malevir, _sleep().spell, POINT)
	assert_bool(targets.has(_goblins[0])).is_false()


## Incapacitated : ni action ni action bonus, mais il peut se déplacer.
func test_a_drowsy_creature_can_only_move() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	assert_str(AttackAction.new(goblin, _fighter, goblin.definition.weapons[0]).validate(_state)).is_equal(
		Action.INCAPACITATED
	)
	assert_str(StandardAction.new(goblin, StandardAction.DASH).validate(_state)).is_equal(Action.INCAPACITATED)
	assert_str(MoveAction.new(goblin, Vector2i(7, 4)).validate(_state)).is_empty()


## « until the end of its next turn, at which point it must repeat the
## save. If the target fails the second save, the target has the
## Unconscious condition for the duration. »
func test_failing_the_second_save_puts_it_to_sleep() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	var events := _run(EndTurnAction.new(goblin), [1])
	assert_bool(_has_event(events, CombatantFellAsleepEvent)).is_true()
	assert_bool(goblin.asleep).is_true()
	assert_bool(goblin.is_down()).is_true()
	assert_bool(Effects.has_effect(_state, goblin, Effect.ASLEEP)).is_true()
	assert_bool(Effects.has_effect(_state, goblin, Effect.DROWSY)).is_false()
	assert_bool(Effects.has_effect(_state, goblin, Effect.PRONE)).is_true()
	assert_bool(goblin.held.is_empty()).is_true()


func test_succeeding_the_second_save_frees_it() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	_run(EndTurnAction.new(goblin), [20])
	assert_bool(Effects.has_effect(_state, goblin, Effect.DROWSY)).is_false()
	assert_bool(goblin.asleep).is_false()


## « The spell ends on a target if it takes damage » : il se réveille, à
## terre.
func test_damage_wakes_a_sleeper() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	_run(EndTurnAction.new(goblin), [1])
	var events := HitPoints.apply_damage(_state, goblin, 1, DamageType.Type.FIRE)
	assert_bool(goblin.asleep).is_false()
	assert_bool(goblin.is_down()).is_false()
	assert_bool(Effects.has_effect(_state, goblin, Effect.PRONE)).is_true()
	assert_object(events[0]).is_instanceof(DamageDealtEvent)
	assert_object(events[1]).is_instanceof(EffectEndedEvent)
	assert_str((events[1] as EffectEndedEvent).effect_id).is_equal(Effect.ASLEEP)


func test_damage_also_ends_the_drowsiness() -> void:
	_cast_one_drowsy()
	HitPoints.apply_damage(_state, _goblins[0], 1, DamageType.Type.FIRE)
	assert_bool(Effects.has_effect(_state, _goblins[0], Effect.DROWSY)).is_false()


## Concentration perdue : le sort cesse pour tous.
func test_losing_concentration_wakes_everyone() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	_run(EndTurnAction.new(goblin), [1])
	Concentration.lose(_state, _malevir, ConcentrationLostEvent.DAMAGE)
	assert_bool(goblin.asleep).is_false()
	assert_bool(Effects.has_effect(_state, goblin, Effect.ASLEEP)).is_false()


## Une minute : à la fin de la Concentration (10 rounds), il se réveille.
func test_the_spell_lasts_one_minute() -> void:
	_cast_one_drowsy()
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	_run(EndTurnAction.new(goblin), [1])
	var effect := Effects.effect_on(_state, goblin, Effect.ASLEEP)
	assert_int(effect.value).is_equal(_state.round + 10)
	_state.round = effect.value
	Effects.expire_rounds(_state, _malevir)
	assert_bool(goblin.asleep).is_false()


## Tous les ennemis endormis : ils sont à la merci du groupe, le combat est
## gagné (décision de MJ, comme des ennemis assommés).
func test_all_enemies_asleep_ends_the_fight() -> void:
	_fight([Vector2i(5, 3)])
	_run(_sleep(), [1])
	var goblin := _goblins[0]
	_end_turns_until(goblin)
	_run(EndTurnAction.new(goblin), [1])
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


## Hors du plateau, aucune case : refusé ; à portée si l'une des cases
## l'est (ici, une portée réduite à 10 ft).
func test_the_point_must_be_on_the_board_and_within_range() -> void:
	assert_str(_sleep(Vector2i(20, 20)).validate(_state)).is_equal(Action.INVALID_CHOICE)
	_sleep().spell.range_feet = 10
	assert_str(_sleep(Vector2i(8, 3)).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	assert_str(_sleep(Vector2i(3, 3)).validate(_state)).is_empty()


func test_careful_spell_does_not_apply_to_sleep() -> void:
	var cast := _sleep()
	cast.metamagic = MetamagicFeature.CAREFUL_SPELL
	assert_str(cast.validate(_state)).is_equal(Action.METAMAGIC_UNSUITED)


func test_the_record_keeps_the_point() -> void:
	var entry := _sleep().to_dict()
	assert_array(entry["point"]).contains_exactly([6, 3])
	assert_bool(entry.has("direction")).is_false()
	var read := CastSpellAction.from_dict(_state, _malevir, entry) as CastSpellAction
	assert_object(read.point).is_equal(POINT)
