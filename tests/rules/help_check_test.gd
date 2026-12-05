## Action Aider, troisième usage (SRD « Assist an Ability Check ») : on
## choisit une compétence que l'on maîtrise et un allié. Il a l'avantage à
## son prochain test avec cette compétence, jusqu'au début du prochain tour
## de l'aidant. Décision de MJ : « near enough to assist verbally or
## physically » devient « l'aidant et l'allié se voient ».
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

## Un muret de cases bloquées : le Guerrier, en (0, 2), est hors de vue du
## gobelin en (9, 7), mais voit le Roublard en (0, 0).
const COVER: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 3), Vector2i(0, 3), Vector2i(1, 1)]

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant


## Roublard (joue en premier, refuse l'échange d'Alert) et Guerrier complet,
## contre des gobelins (40 PV).
func _fight(
	rogue_cell: Vector2i, fighter_cell: Vector2i, goblin_cells: Array[Vector2i], blocked: Array[Vector2i] = []
) -> void:
	var starts: Array[Vector2i] = [fighter_cell, rogue_cell]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, goblin_cells, blocked)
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
	for goblin: Combatant in _state.combatants.slice(2):
		goblin.definition.max_hp = 40
		goblin.hp = 40


func _goblin() -> Combatant:
	return _state.combatants[2]


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(_state)).is_empty()
	return action.execute(_state, _dice(rolls))


func _end_turns_until(who: Combatant) -> void:
	_run(EndTurnAction.new(_state.active()), [10, 10, 10])
	while _state.active() != who:
		_run(EndTurnAction.new(_state.active()), [10, 10, 10])


func _event(events: Array[CombatEvent], type: Script) -> CombatEvent:
	for event in events:
		if is_instance_of(event, type):
			return event
	return null


# --- Aider ---------------------------------------------------------------------


func test_assisting_gives_the_ally_advantage_on_its_next_check_with_that_skill() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	var events := _run(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION))
	assert_bool(_state.action_used).is_true()
	var given := _event(events, AssistGivenEvent) as AssistGivenEvent
	assert_object(given).is_not_null()
	assert_object(given.ally).is_same(_fighter)
	assert_str(given.skill).is_equal(CharacterDef.PERCEPTION)
	var assist := Effects.effect_on(_state, _fighter, Effect.ASSISTED)
	assert_object(assist).is_not_null()
	assert_str(assist.skill).is_equal(CharacterDef.PERCEPTION)
	assert_object(assist.source).is_same(_rogue)


func test_the_assisted_check_rolls_two_dice_and_uses_the_help() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	_run(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION))
	_end_turns_until(_fighter)
	# Un gobelin caché (DD 15) : 4 et 13, avec l'avantage on garde 13 ;
	# 13 + 3 = 16, trouvé.
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin(), _goblin(), Effect.Expiry.UNTIL_REMOVED, 15))
	var events := _run(SearchAction.new(_fighter), [4, 13])
	var assisted := _event(events, CheckAssistedEvent) as CheckAssistedEvent
	assert_object(assisted).is_not_null()
	assert_object(assisted.helper).is_same(_rogue)
	var searched := _event(events, SearchAttemptedEvent) as SearchAttemptedEvent
	assert_int(searched.total()).is_equal(16)
	assert_array(searched.found).contains_exactly([_goblin()])
	# L'aide ne sert qu'une fois.
	assert_object(Effects.effect_on(_state, _fighter, Effect.ASSISTED)).is_null()


func test_a_check_with_another_skill_keeps_the_help() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)], COVER)
	_run(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION))
	_end_turns_until(_fighter)
	# Se cacher (Discrétion) : pas l'aide en Perception. Cotte de mailles :
	# désavantage, deux d20.
	var events := _run(HideAction.new(_fighter), [10, 10])
	assert_object(_event(events, CheckAssistedEvent)).is_null()
	assert_object(Effects.effect_on(_state, _fighter, Effect.ASSISTED)).is_not_null()


func test_help_cancels_the_armor_disadvantage_on_stealth() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)], COVER)
	_run(HelpAction.assist(_rogue, _fighter, CharacterDef.STEALTH))
	_end_turns_until(_fighter)
	# Avantage (l'aide) et désavantage (cotte de mailles) s'annulent : un d20.
	var events := _run(HideAction.new(_fighter), [12])
	var hide := _event(events, HideAttemptedEvent) as HideAttemptedEvent
	assert_object(hide).is_not_null()
	assert_int(hide.total()).is_equal(15)
	assert_object(_event(events, CheckAssistedEvent)).is_not_null()


func test_the_help_ends_at_the_start_of_the_helpers_next_turn() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	_run(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION))
	_end_turns_until(_rogue)
	assert_object(Effects.effect_on(_state, _fighter, Effect.ASSISTED)).is_null()


func test_one_can_only_assist_with_a_proficient_skill() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	# Le Roublard ne maîtrise pas l'Athlétisme.
	assert_str(HelpAction.assist(_rogue, _fighter, CharacterDef.ATHLETICS).validate(_state)).is_equal(
		Action.NOT_PROFICIENT
	)
	assert_str(HelpAction.assist(_rogue, _fighter, CharacterDef.ACROBATICS).validate(_state)).is_empty()


func test_helper_and_ally_must_see_each_other() -> void:
	# Un mur entre les deux.
	var wall: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4)]
	_fight(Vector2i(0, 0), Vector2i(3, 0), [Vector2i(9, 7)], wall)
	assert_str(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION).validate(_state)).is_equal(
		Action.TARGET_NOT_VISIBLE
	)


func test_far_away_but_in_sight_is_enough() -> void:
	_fight(Vector2i(0, 0), Vector2i(8, 0), [Vector2i(9, 7)])
	assert_str(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION).validate(_state)).is_empty()


func test_no_help_for_oneself_an_enemy_or_an_unconscious_ally() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	assert_str(HelpAction.assist(_rogue, _rogue, CharacterDef.PERCEPTION).validate(_state)).is_equal(Action.NO_TARGET)
	assert_str(HelpAction.assist(_rogue, _goblin(), CharacterDef.PERCEPTION).validate(_state)).is_equal(
		Action.NO_TARGET
	)
	HitPoints.apply_damage(_state, _fighter, _fighter.hp, DamageType.Type.SLASHING)
	assert_str(HelpAction.assist(_rogue, _fighter, CharacterDef.PERCEPTION).validate(_state)).is_equal(Action.NO_TARGET)


func test_escaping_a_grapple_uses_the_assisted_skill() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	_run(HelpAction.assist(_rogue, _fighter, CharacterDef.ACROBATICS))
	# Sans aide, le Guerrier prend l'Athlétisme (+5) ; aidé en Acrobaties,
	# il prend les Acrobaties (+3, avec l'avantage).
	assert_str(EscapeGrappleAction.skill(null, _fighter)).is_equal(CharacterDef.ATHLETICS)
	assert_str(EscapeGrappleAction.skill(_state, _fighter)).is_equal(CharacterDef.ACROBATICS)


func test_assisting_is_recorded_and_read_back() -> void:
	_fight(Vector2i(0, 0), Vector2i(0, 2), [Vector2i(9, 7)])
	var entry := HelpAction.assist(_rogue, _fighter, CharacterDef.STEALTH).to_dict()
	var decoded := CombatRecord.action_from_dict(_state, _rogue, entry) as HelpAction
	assert_object(decoded).is_not_null()
	assert_object(decoded.target).is_same(_fighter)
	assert_str(decoded.skill).is_equal(CharacterDef.STEALTH)
	(
		assert_object(
			CombatRecord.action_from_dict(_state, _rogue, {"type": HelpAction.RECORD, "cell": [0, 2], "skill": "nope"})
		)
		. is_null()
	)


# --- Fiches --------------------------------------------------------------------


func test_sheets_list_their_skill_proficiencies() -> void:
	var fighter := Fixtures.fighter_lvl1()
	for skill: StringName in [
		CharacterDef.ATHLETICS,
		CharacterDef.INTIMIDATION,
		CharacterDef.PERCEPTION,
		CharacterDef.PERSUASION,
		CharacterDef.MEDICINE,
		CharacterDef.STEALTH,
		CharacterDef.ACROBATICS,
		CharacterDef.INSIGHT
	]:
		assert_bool(fighter.is_skill_proficient(skill)).override_failure_message("Guerrier : %s" % skill).is_true()
	assert_int(fighter.skill_proficiencies.size()).is_equal(8)
	var rogue := Fixtures.rogue_lvl1()
	for skill: StringName in [
		CharacterDef.SLEIGHT_OF_HAND,
		CharacterDef.STEALTH,
		CharacterDef.PERCEPTION,
		CharacterDef.ACROBATICS,
		CharacterDef.PERSUASION,
		CharacterDef.DECEPTION
	]:
		assert_bool(rogue.is_skill_proficient(skill)).override_failure_message("Roublard : %s" % skill).is_true()
	assert_int(rogue.skill_proficiencies.size()).is_equal(6)
	assert_bool(rogue.is_skill_proficient(CharacterDef.ATHLETICS)).is_false()
