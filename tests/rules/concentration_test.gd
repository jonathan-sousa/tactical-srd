## Préparer un sort (SRD « Ready ») et la Concentration : « When you Ready a
## spell, you cast it as normal (expending any resources used to cast it)
## but hold its energy, which you release with your Reaction when the
## trigger occurs. […] holding on to the spell's magic requires
## Concentration, which you can maintain up to the start of your next
## turn. If your Concentration is broken, the spell dissipates. » Dégâts :
## sauvegarde de Constitution, DD 10 ou la moitié des dégâts (30 au plus) ;
## Neutralisé ou mort : la Concentration cesse.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant
var _wand: MagicItemDef


## Roublard (joue en premier) avec la baguette en main (7 charges),
## Guerrier, et un gobelin à 40 PV.
func _fight(goblin_cell: Vector2i = Vector2i(6, 2)) -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 2), Vector2i(0, 0)]
	var goblins: Array[Vector2i] = [goblin_cell]
	var encounter := Fixtures.party_encounter(Vector2i(30, 8), starts, goblins)
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.rogue_lvl1()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([2, 20, 2]))
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	if _state.pending is InitiativeSwapWindow:
		DeclineSwapAction.new(_rogue).execute(_state, _dice([]))
	assert_object(_state.active()).is_same(_rogue)
	_wand = Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(_rogue, _wand, 1)
	_rogue.quantities[_wand.id] = _wand.charges
	_rogue.held.clear()
	_rogue.held.append(_wand)
	_goblin().definition.max_hp = 40
	_goblin().hp = 40


func _goblin() -> Combatant:
	return _state.combatants[2]


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _run(action: Action, rolls: Array = []) -> Array[CombatEvent]:
	assert_str(action.validate(_state)).is_empty()
	return action.execute(_state, _dice(rolls))


func _ready_magic(charges: int = 1) -> ReadyAction:
	return ReadyAction.new(_rogue, MagicAction.ID, ReadyAction.ADJACENT, null, &"", charges)


func _darts(target: Combatant, count: int) -> Array[Combatant]:
	var targets: Array[Combatant] = []
	for i in count:
		targets.append(target)
	return targets


func _event(events: Array[CombatEvent], type: Script) -> CombatEvent:
	for event in events:
		if is_instance_of(event, type):
			return event
	return null


func test_readying_magic_spends_the_charges_and_concentrates() -> void:
	_fight()
	_run(_ready_magic(2))
	assert_bool(_state.action_used).is_true()
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(5)
	assert_bool(Effects.has_effect(_state, _rogue, Effect.CONCENTRATING)).is_true()
	var plan := Ready.readied_plan(_state, _rogue)
	assert_str(plan.response).is_equal(MagicAction.ID)
	assert_int(plan.charges).is_equal(2)


func test_readying_magic_needs_a_wand_and_charges() -> void:
	_fight()
	assert_str(_ready_magic(4).validate(_state)).is_equal(Action.INVALID_CHOICE)
	_rogue.quantities[_wand.id] = 1
	assert_str(_ready_magic(2).validate(_state)).is_equal(Action.NO_USES_LEFT)
	_rogue.items.erase(_wand)
	_rogue.held.clear()
	assert_str(_ready_magic(1).validate(_state)).is_equal(Action.NO_WEAPON)


func test_the_held_spell_is_released_by_the_reaction_without_new_charges() -> void:
	_fight()
	_run(_ready_magic(1))
	var plan := Ready.readied_plan(_state, _rogue)
	var release := MagicAction.new(_rogue, _wand, 1, _darts(_goblin(), 3))
	release.readied = true
	assert_bool(plan.accepts(release, _goblin())).is_true()
	assert_str(release.validate(_state)).is_empty()
	var events := release.execute(_state, _dice([1, 2, 3]))
	assert_int(_goblin().hp).is_equal(40 - (2 + 3 + 4))
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(6)
	var missile := _event(events, MagicMissileCastEvent) as MagicMissileCastEvent
	assert_int(missile.charges_left).is_equal(6)
	# Plus d'autre fléchette qu'au moment de préparer.
	var more := MagicAction.new(_rogue, _wand, 2, _darts(_goblin(), 4))
	more.readied = true
	assert_bool(plan.accepts(more, _goblin())).is_false()


func test_the_released_spell_needs_one_living_target_per_dart() -> void:
	_fight()
	_run(_ready_magic(1))
	var too_few := MagicAction.new(_rogue, _wand, 1, _darts(_goblin(), 2))
	too_few.readied = true
	assert_str(too_few.validate(_state)).is_equal(Action.INVALID_CHOICE)
	var too_many_charges := MagicAction.new(_rogue, _wand, 4, _darts(_goblin(), 6))
	too_many_charges.readied = true
	assert_str(too_many_charges.validate(_state)).is_equal(Action.INVALID_CHOICE)
	_goblin().hp = 0
	_goblin().dead = true
	var at_the_dead := MagicAction.new(_rogue, _wand, 1, _darts(_goblin(), 3))
	at_the_dead.readied = true
	assert_str(at_the_dead.validate(_state)).is_equal(Action.NO_TARGET)


func test_damage_calls_for_a_constitution_save() -> void:
	_fight()
	_run(_ready_magic(1))
	# 7 dégâts : DD 10. Constitution 15 (+2), sans maîtrise : 7 + 2 = 9, raté.
	# Le jet prend les dés de l'action en cours (CombatState.current_dice).
	_state.current_dice = _dice([7])
	var events := HitPoints.apply_damage(_state, _rogue, 7, DamageType.Type.SLASHING)
	var save := _event(events, ConcentrationSaveRolledEvent) as ConcentrationSaveRolledEvent
	assert_object(save).is_not_null()
	assert_int(save.dc).is_equal(10)
	assert_int(save.total()).is_equal(9)
	assert_bool(save.success).is_false()
	assert_bool(Effects.has_effect(_state, _rogue, Effect.CONCENTRATING)).is_false()
	assert_object(Ready.readied_plan(_state, _rogue)).is_null()
	assert_object(_event(events, ConcentrationLostEvent)).is_not_null()


func test_a_successful_save_keeps_the_spell() -> void:
	_fight()
	_run(_ready_magic(1))
	_state.current_dice = _dice([12])
	var events := HitPoints.apply_damage(_state, _rogue, 3, DamageType.Type.SLASHING)
	assert_bool((_event(events, ConcentrationSaveRolledEvent) as ConcentrationSaveRolledEvent).success).is_true()
	assert_bool(Effects.has_effect(_state, _rogue, Effect.CONCENTRATING)).is_true()
	assert_object(Ready.readied_plan(_state, _rogue)).is_not_null()


func test_the_dc_is_half_the_damage_when_higher_capped_at_30() -> void:
	assert_int(Concentration.save_dc(7)).is_equal(10)
	assert_int(Concentration.save_dc(25)).is_equal(12)
	assert_int(Concentration.save_dc(90)).is_equal(30)


func test_falling_unconscious_breaks_concentration() -> void:
	_fight()
	_run(_ready_magic(1))
	var events := HitPoints.apply_damage(_state, _rogue, _rogue.hp, DamageType.Type.SLASHING)
	assert_bool(Effects.has_effect(_state, _rogue, Effect.CONCENTRATING)).is_false()
	assert_object(Ready.readied_plan(_state, _rogue)).is_null()
	assert_object(_event(events, ConcentrationLostEvent)).is_not_null()
	assert_object(_event(events, ConcentrationSaveRolledEvent)).is_null()


func test_the_spell_dissipates_at_the_start_of_the_next_turn() -> void:
	_fight()
	_run(_ready_magic(1))
	_run(EndTurnAction.new(_rogue), [10])
	while _state.active() != _rogue:
		_run(EndTurnAction.new(_state.active()), [10])
	assert_bool(Effects.has_effect(_state, _rogue, Effect.CONCENTRATING)).is_false()
	assert_object(Ready.readied_plan(_state, _rogue)).is_null()
	assert_int(_rogue.quantity_of(_wand.id)).is_equal(6)


func test_readying_magic_draws_the_wand_with_the_free_interaction() -> void:
	_fight()
	_rogue.held.clear()
	_run(_ready_magic(1))
	assert_array(_rogue.held).contains([_wand])
	assert_bool(_state.object_interaction_used).is_true()


func test_readying_the_last_charge_rolls_for_the_wand() -> void:
	_fight()
	_rogue.quantities[_wand.id] = 1
	# Dernière charge : 1d20 = 1, la baguette tombe en poussière, mais le
	# sort est lancé et gardé.
	var events := _run(_ready_magic(1), [1])
	var spent := _event(events, ChargesSpentEvent) as ChargesSpentEvent
	assert_bool(spent.destroyed).is_true()
	assert_object(_rogue.item_by_id(_wand.id)).is_null()
	var release := MagicAction.new(_rogue, _wand, 1, _darts(_goblin(), 3))
	release.readied = true
	assert_str(release.validate(_state)).is_empty()


func test_readying_magic_is_recorded_and_read_back() -> void:
	_fight()
	var decoded := CombatRecord.action_from_dict(_state, _rogue, _ready_magic(3).to_dict()) as ReadyAction
	assert_object(decoded).is_not_null()
	assert_str(decoded.response).is_equal(MagicAction.ID)
	assert_int(decoded.charges).is_equal(3)
