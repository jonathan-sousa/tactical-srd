## Bouclier (ShieldSpell) : touché par un jet d'attaque, Malevir peut le
## lancer par sa réaction (ShieldWindow). +5 à la CA jusqu'au début de son
## prochain tour, contre l'attaque qui l'a touché aussi ; un 20 naturel
## touche quand même ; aucun dégât de Projectile magique. CA de Malevir : 11
## (10 + Dextérité), 9 PV. Gobelin : cimeterre, +4 au toucher, 1d6 + 2.
## Malevir lance aussi Bouclier une fois sans emplacement (Magic Initiate) :
## sauf dans le test de ce don, cet usage est déjà pris.
extends "res://tests/helpers/rules_suite.gd"

var _sorcerer: Combatant
var _goblin: Combatant


## Malevir en (1, 1), un gobelin au contact en (2, 1) qui joue d'abord, un
## second en `second_goblin` s'il est donné. `free_cast` : l'usage de Magic
## Initiate reste.
func _fight(second_goblin: Vector2i = Vector2i(-1, -1), free_cast: bool = false) -> void:
	var goblins: Array[Vector2i] = [Vector2i(2, 1)]
	var rolls := [1, 20]
	if second_goblin.x >= 0:
		goblins.append(second_goblin)
		rolls.append(19)
	var starts: Array[Vector2i] = [Vector2i(1, 1)]
	var party: Array[CharacterDef] = [Fixtures.malevir_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice(rolls))
	_sorcerer = _state.combatants[0]
	_goblin = _state.combatants[1]
	assert_object(_state.active()).is_same(_goblin)
	if not free_cast:
		_sorcerer.spend_use(Feature.MAGIC_INITIATE_WIZARD)


func after_test() -> void:
	if _state != null:
		_state.release()


## Le gobelin attaque Malevir avec ce d20 (et ces dés de dégâts).
func _goblin_attacks(rolls: Array, attacker: Combatant = null) -> Array[CombatEvent]:
	return _run(AttackAction.new(attacker if attacker != null else _goblin, _sorcerer), rolls)


func _attack_of(events: Array[CombatEvent]) -> AttackResult:
	return (_events_of(events, AttackRolledEvent)[0] as AttackRolledEvent).result


func test_a_hit_offers_shield_to_the_target() -> void:
	_fight()
	var events := _goblin_attacks([10])
	assert_bool(_has_event(events, AttackRolledEvent)).is_false()
	var window := _state.pending as ShieldWindow
	assert_object(window).is_not_null()
	assert_object(window.decider).is_same(_sorcerer)
	assert_int(window.result.total()).is_equal(14)
	assert_bool(ShieldSpell.turns_into_miss(window.result)).is_true()


func test_shield_raises_the_armor_class_against_the_triggering_attack() -> void:
	_fight()
	_goblin_attacks([10])
	var events := _run(CastShieldAction.new(_sorcerer))
	var cast := _events_of(events, ShieldCastEvent)[0] as ShieldCastEvent
	assert_int(cast.armor_class).is_equal(16)
	assert_int(cast.slots_left).is_equal(1)
	var attack := _attack_of(events)
	assert_bool(attack.hit).is_false()
	assert_int(attack.target_armor_class).is_equal(16)
	assert_int(_sorcerer.hp).is_equal(9)
	assert_bool(_sorcerer.reaction_available).is_false()
	assert_int(ArmorClass.of(_state, _sorcerer)).is_equal(16)
	assert_int(_sorcerer.armor_class()).is_equal(11)


func test_a_hit_that_beats_the_new_armor_class_still_hits() -> void:
	_fight()
	# 13 + 4 = 17 contre CA 16 ; 1d6 + 2 : 3 + 2.
	_goblin_attacks([13])
	assert_bool(ShieldSpell.turns_into_miss((_state.pending as ShieldWindow).result)).is_false()
	var events := _run(CastShieldAction.new(_sorcerer), [3])
	assert_bool(_attack_of(events).hit).is_true()
	assert_int(_sorcerer.hp).is_equal(4)


func test_a_natural_twenty_still_hits() -> void:
	_fight()
	_goblin_attacks([20])
	var window := _state.pending as ShieldWindow
	assert_bool(ShieldSpell.turns_into_miss(window.result)).is_false()
	assert_object(window.automatic_answer()).is_instanceof(DeclineShieldAction)


func test_declining_lets_the_attack_hit() -> void:
	_fight()
	_goblin_attacks([10])
	var events := _run(DeclineShieldAction.new(_sorcerer), [4])
	assert_bool(_attack_of(events).hit).is_true()
	assert_int(_sorcerer.hp).is_equal(3)
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(2)
	assert_bool(_sorcerer.reaction_available).is_true()


func test_a_miss_asks_nothing() -> void:
	_fight()
	var events := _goblin_attacks([5])
	assert_object(_state.pending).is_null()
	assert_bool(_attack_of(events).hit).is_false()


func test_the_automatic_answer_casts_shield_when_it_turns_the_hit_into_a_miss() -> void:
	_fight()
	_goblin_attacks([10])
	assert_object((_state.pending as ShieldWindow).automatic_answer()).is_instanceof(CastShieldAction)


func test_shield_lasts_until_the_start_of_the_casters_next_turn() -> void:
	_fight(Vector2i(1, 2))
	_goblin_attacks([10])
	_run(CastShieldAction.new(_sorcerer))
	_end_turns_until(_state.combatants[2])
	# Second gobelin : 11 + 4 = 15, raté contre CA 16, sans question.
	var events := _goblin_attacks([11], _state.combatants[2])
	assert_object(_state.pending).is_null()
	assert_bool(_attack_of(events).hit).is_false()
	_end_turns_until(_sorcerer)
	assert_bool(Effects.has_effect(_state, _sorcerer, Effect.SHIELDED)).is_false()
	assert_int(ArmorClass.of(_state, _sorcerer)).is_equal(11)


func test_no_shield_without_a_reaction_or_a_slot() -> void:
	_fight()
	_sorcerer.reaction_available = false
	_goblin_attacks([10, 1])
	assert_object(_state.pending).is_null()
	_end_turns_until_next(_goblin)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_sorcerer.spend_use(Feature.SPELLCASTING)
	_goblin_attacks([10, 1])
	assert_object(_state.pending).is_null()


## Paralysé, il garde sa réaction (elle revient à son tour) mais ne peut pas
## la prendre (condition Incapacitated) : rien ne lui est proposé.
func test_no_shield_while_incapacitated() -> void:
	_fight()
	Effects.add_effect(_state, Effect.new(Effect.PARALYZED, _sorcerer, _goblin, Effect.Expiry.UNTIL_REMOVED))
	assert_bool(_sorcerer.reaction_available).is_true()
	# Avantage (deux d20), puis coup critique au contact (deux d6).
	_goblin_attacks([10, 10, 1, 1])
	assert_object(_state.pending).is_null()


func test_a_slot_spent_on_the_enemys_turn_leaves_the_casters_own_turn_free() -> void:
	_fight()
	_goblin_attacks([10])
	_run(CastShieldAction.new(_sorcerer))
	_end_turns_until(_sorcerer)
	var missile := _spell(&"magic_missile")
	var targets: Array[Combatant] = [_goblin, _goblin, _goblin]
	assert_str(CastSpellAction.new(_sorcerer, missile, targets).validate(_state)).is_empty()


func test_shield_is_not_cast_from_the_spells_page() -> void:
	_fight()
	_end_turns_until(_sorcerer)
	var none: Array[Combatant] = []
	var cast := CastSpellAction.new(_sorcerer, _spell(&"shield"), none)
	assert_str(cast.validate(_state)).is_equal(Action.CAST_AS_REACTION)
	assert_int(cast.cost(_state)).is_equal(Action.Cost.REACTION)
	assert_bool(ReadyAction.can_ready(_spell(&"shield"))).is_false()


func test_a_shielded_creature_takes_no_damage_from_magic_missile() -> void:
	_fight()
	Effects.add_effect(_state, Effect.new(Effect.SHIELDED, _sorcerer, _sorcerer, Effect.Expiry.START_OF_SOURCE_TURN))
	var targets: Array[Combatant] = [_sorcerer, _goblin]
	var damage: Array[int] = [3, 3]
	MagicMissile.strike(_state, _spell(&"magic_missile"), targets, damage)
	assert_int(_sorcerer.hp).is_equal(9)
	assert_int(_goblin.hp).is_equal(7)


func test_shield_against_an_opportunity_attack_lets_the_move_go_on() -> void:
	_fight()
	_end_turns_until(_sorcerer)
	_run(MoveAction.new(_sorcerer, Vector2i(1, 4)))
	assert_object(_state.pending).is_instanceof(ReactionWindow)
	_run(OpportunityAttackAction.new(_goblin), [10])
	assert_object(_state.pending).is_instanceof(ShieldWindow)
	var events := _run(CastShieldAction.new(_sorcerer))
	assert_bool(_attack_of(events).hit).is_false()
	assert_object(_state.pending).is_null()
	assert_object(_sorcerer.cell).is_equal(Vector2i(1, 4))


func test_shield_answers_are_recorded() -> void:
	_fight()
	for action: Action in [CastShieldAction.new(_sorcerer), DeclineShieldAction.new(_sorcerer)]:
		var read := CombatRecord.action_from_dict(_state, _sorcerer, action.to_dict())
		assert_object(read).is_instanceof(action.get_script())


func _spell(id: StringName) -> SpellDef:
	for known in CastSpellAction.spells_of(_sorcerer):
		if known.id == id:
			return known
	return null


func test_magic_initiate_casts_shield_once_without_a_slot() -> void:
	_fight(Vector2i(-1, -1), true)
	_goblin_attacks([10])
	assert_str(PromptTexts.shield_prompt(_state.pending as ShieldWindow)).contains("(réaction, ")
	assert_str(PromptTexts.shield_prompt(_state.pending as ShieldWindow)).contains(", sans emplacement) ?")
	var events := _run(CastShieldAction.new(_sorcerer))
	var cast := _events_of(events, ShieldCastEvent)[0] as ShieldCastEvent
	assert_str(cast.free_cast.id).is_equal(Feature.MAGIC_INITIATE_WIZARD)
	assert_int(cast.slots_left).is_equal(2)
	assert_str(LogTexts.shield_cast_line(cast)).contains(", sans emplacement) : CA 16")
	assert_int(_sorcerer.uses_left(Feature.MAGIC_INITIATE_WIZARD)).is_equal(0)
	assert_int(_sorcerer.uses_left(Feature.SPELLCASTING)).is_equal(2)
