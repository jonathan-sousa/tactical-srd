## Renvoi des morts-vivants (Conduit divin du Clerc niveau 2, SRD « Turn
## Undead ») : « As a Magic action, you present your Holy Symbol and
## censure Undead creatures. Each Undead of your choice within 30 feet of
## you must make a Wisdom saving throw. If the creature fails its save, it
## has the Frightened and Incapacitated conditions for 1 minute. For that
## duration, it tries to move as far from you as it can on its turns. This
## effect ends early on the creature if it takes any damage, if you have the
## Incapacitated condition, or if you die. »
##
## Thorgrim au niveau 2 (Sagesse 17 : DD 13) en (2, 2), Rollo en (2, 3),
## puis trois squelettes (Sagesse 8 : -1) : au contact en (3, 2), à 30 ft en
## (8, 2), à 35 ft en (9, 3).
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")
const FreeportFixtures := preload("res://tests/helpers/freeport_fixtures.gd")
const SKELETON_CELLS: Array[Vector2i] = [Vector2i(3, 2), Vector2i(8, 2), Vector2i(9, 3)]

var _thorgrim: Combatant
var _rollo: Combatant
var _skeletons: Array[Combatant] = []


func before_test() -> void:
	_fight(LevelTwo.thorgrim_lvl2(), FreeportFixtures.skeleton())


func _fight(thorgrim: CharacterDef, enemy: CharacterDef) -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, SKELETON_CELLS, [], enemy)
	var party: Array[CharacterDef] = [thorgrim, LevelTwo.rollo_lvl2()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 15, 5, 4, 3]))
	_thorgrim = _state.combatants[0]
	_rollo = _state.combatants[1]
	_skeletons.clear()
	for combatant in _state.combatants:
		if combatant.side == Combatant.Side.ENEMY:
			_skeletons.append(combatant)
	assert_object(_state.active()).is_same(_thorgrim)


## Le premier squelette rate (5 - 1 = 4), le second réussit (15 - 1 = 14).
func _turn_the_first() -> Array[CombatEvent]:
	return _run(TurnUndeadAction.new(_thorgrim), [5, 15])


func _is_turned(skeleton: Combatant) -> bool:
	return Effects.has_effect_from(_state, skeleton, Effect.TURNED, _thorgrim)


## Bloc du Skeleton : CA 14, 13 PV, vulnérable aux dégâts contondants,
## immunisé contre le poison et les conditions Empoisonné et Épuisement.
func test_the_skeleton_follows_its_stat_block() -> void:
	var skeleton := _skeletons[0]
	assert_str(skeleton.definition.creature_type).is_equal(CharacterDef.UNDEAD)
	assert_int(ArmorClass.of(_state, skeleton)).is_equal(14)
	assert_int(skeleton.hp).is_equal(13)
	assert_int(DamageDefenses.adjust(skeleton, 5, DamageType.Type.BLUDGEONING)).is_equal(10)
	assert_int(DamageDefenses.adjust(skeleton, 5, DamageType.Type.POISON)).is_equal(0)
	assert_bool(Conditions.is_immune(skeleton, Effect.POISONED)).is_true()
	assert_bool(Conditions.is_immune(skeleton, Conditions.EXHAUSTION)).is_true()
	assert_bool(Conditions.is_immune(_rollo, Effect.POISONED)).is_false()


## Une morsure venimeuse ne l'empoisonne pas : pas même de sauvegarde.
func test_the_skeleton_cannot_be_poisoned() -> void:
	var bite := FreeportFixtures.serpent_bite()
	assert_array(Conditions.on_hit(_state, _thorgrim, _skeletons[0], bite, _dice([]))).is_empty()
	assert_bool(Effects.has_effect(_state, _skeletons[0], Effect.POISONED)).is_false()


## Chaque mort-vivant ennemi à 30 ft ou moins sauvegarde, dans l'ordre
## d'initiative ; raté, il est effrayé et neutralisé (renvoyé) par Thorgrim.
func test_the_undead_that_fail_are_turned() -> void:
	var events := _turn_the_first()
	var used := _events_of(events, TurnUndeadUsedEvent)[0] as TurnUndeadUsedEvent
	assert_array(used.targets).contains_exactly([_skeletons[0], _skeletons[1]])
	assert_int(used.dc).is_equal(13)
	var saves := _events_of(events, SavingThrowRolledEvent)
	assert_int(saves.size()).is_equal(2)
	assert_int((saves[0] as SavingThrowRolledEvent).ability).is_equal(Abilities.Ability.WISDOM)
	assert_str((saves[0] as SavingThrowRolledEvent).reason).is_equal(TurnUndeadAction.REASON)
	assert_bool(_is_turned(_skeletons[0])).is_true()
	assert_bool(Effects.has_effect_from(_state, _skeletons[0], Effect.FRIGHTENED, _thorgrim)).is_true()
	var applied := _events_of(events, EffectAppliedEvent)
	assert_int(applied.size()).is_equal(1)
	assert_str((applied[0] as EffectAppliedEvent).effect_id).is_equal(Effect.TURNED)
	assert_bool(_is_turned(_skeletons[1])).is_false()
	assert_bool(_is_turned(_skeletons[2])).is_false()
	assert_int(_thorgrim.uses_left(Feature.CHANNEL_DIVINITY)).is_equal(1)
	assert_bool(_state.action_used).is_true()


## « for 1 minute » : 10 rounds, comptés au tour de Thorgrim.
func test_the_turning_lasts_one_minute() -> void:
	_turn_the_first()
	for id: StringName in [Effect.TURNED, Effect.FRIGHTENED]:
		var effect := Effects.effect_on(_state, _skeletons[0], id)
		assert_object(effect.source).is_same(_thorgrim)
		assert_int(effect.expiry).is_equal(Effect.Expiry.ROUND_REACHED)
		assert_int(effect.value).is_equal(_state.round + TurnUndeadAction.ROUNDS)


func test_without_undead_within_30_feet_there_is_no_target() -> void:
	_fight(LevelTwo.thorgrim_lvl2(), Fixtures.goblin_warrior())
	assert_str(TurnUndeadAction.new(_thorgrim).validate(_state)).is_equal(Action.NO_TARGET)


## Une utilisation de Conduit divin, qu'un Clerc de niveau 1 n'a pas.
func test_it_spends_a_channel_divinity_use() -> void:
	_thorgrim.spend_use(Feature.CHANNEL_DIVINITY)
	_thorgrim.spend_use(Feature.CHANNEL_DIVINITY)
	assert_str(TurnUndeadAction.new(_thorgrim).validate(_state)).is_equal(Action.NO_USES_LEFT)
	_fight(Fixtures.thorgrim_lvl1(), FreeportFixtures.skeleton())
	assert_str(TurnUndeadAction.new(_thorgrim).validate(_state)).is_equal(Action.FEATURE_UNAVAILABLE)


## Neutralisé : il ne fait plus d'attaque d'opportunité, ne compte plus
## comme allié au contact (Pack Tactics, Attaque sournoise), et à son tour
## il ne peut que se déplacer.
func test_a_turned_undead_can_only_move() -> void:
	var leaving := Vector2i(1, 2)
	var reactor := OpportunityAttacks.opportunity_reactor(_state, _thorgrim, _thorgrim.cell, leaving, [])
	assert_object(reactor).is_same(_skeletons[0])
	assert_bool(_state.has_ally_next_to(_skeletons[1], _thorgrim)).is_true()
	_turn_the_first()
	assert_bool(Conditions.is_incapacitated(_state, _skeletons[0])).is_true()
	assert_object(OpportunityAttacks.opportunity_reactor(_state, _thorgrim, _thorgrim.cell, leaving, [])).is_null()
	assert_bool(_state.has_ally_next_to(_skeletons[1], _thorgrim)).is_false()
	var skeleton := _skeletons[0]
	_end_turns_until(skeleton)
	var sword := skeleton.weapon_by_id(&"shortsword")
	assert_str(AttackAction.new(skeleton, _thorgrim, sword).validate(_state)).is_equal(Action.INCAPACITATED)
	assert_str(StandardAction.new(skeleton, StandardAction.DASH).validate(_state)).is_equal(Action.INCAPACITATED)
	assert_str(MoveAction.new(skeleton, Vector2i(4, 2)).validate(_state)).is_empty()


## « it tries to move as far from you as it can on its turns » : l'IA le
## mène sur la case la plus éloignée de Thorgrim qu'il peut atteindre.
func test_the_ai_moves_it_as_far_as_it_can() -> void:
	_turn_the_first()
	var skeleton := _skeletons[0]
	_end_turns_until(skeleton)
	var action := EnemyAI.next_action(_state, skeleton)
	assert_object(action).is_instanceof(MoveAction)
	var farthest := 0
	for cell: Vector2i in Movement.reachable_cells(_state):
		farthest = maxi(farthest, GridPathfinder.chebyshev(cell, _thorgrim.cell))
	assert_int(GridPathfinder.chebyshev((action as MoveAction).destination, _thorgrim.cell)).is_equal(farthest)
	assert_int(farthest).is_greater(1)


## Sans case plus éloignée à atteindre, il finit son tour.
func test_with_nowhere_farther_to_go_it_ends_its_turn() -> void:
	_turn_the_first()
	var skeleton := _skeletons[0]
	_end_turns_until(skeleton)
	_state.movement_left = 0
	assert_object(EnemyAI.next_action(_state, skeleton)).is_instanceof(EndTurnAction)


## « This effect ends early on the creature if it takes any damage ».
func test_damage_ends_the_turning() -> void:
	_turn_the_first()
	var events := HitPoints.apply_damage(_state, _skeletons[0], 2, DamageType.Type.SLASHING)
	assert_bool(_is_turned(_skeletons[0])).is_false()
	assert_bool(Effects.has_effect(_state, _skeletons[0], Effect.FRIGHTENED)).is_false()
	var ended := _events_of(events, EffectEndedEvent)
	assert_int(ended.size()).is_equal(1)
	assert_str((ended[0] as EffectEndedEvent).effect_id).is_equal(Effect.TURNED)


## Des dégâts annulés par une immunité ne comptent pas.
func test_damage_it_is_immune_to_does_not_end_it() -> void:
	_turn_the_first()
	HitPoints.apply_damage(_state, _skeletons[0], 4, DamageType.Type.POISON)
	assert_bool(_is_turned(_skeletons[0])).is_true()


## « if you have the Incapacitated condition, or if you die » : Thorgrim à
## 0 PV, inconscient.
func test_the_turning_ends_when_the_cleric_drops() -> void:
	_turn_the_first()
	var events := HitPoints.apply_damage(_state, _thorgrim, _thorgrim.hp, DamageType.Type.SLASHING)
	assert_bool(_thorgrim.is_down()).is_true()
	assert_bool(_is_turned(_skeletons[0])).is_false()
	assert_bool(Effects.has_effect(_state, _skeletons[0], Effect.FRIGHTENED)).is_false()
	assert_bool(_has_event(events, EffectEndedEvent)).is_true()


func test_the_record_keeps_only_the_action() -> void:
	var entry := TurnUndeadAction.new(_thorgrim).to_dict()
	assert_dict(entry).is_equal({"type": TurnUndeadAction.RECORD})
	var read := CombatRecord.action_from_dict(_state, _thorgrim, entry)
	assert_object(read).is_instanceof(TurnUndeadAction)


## Joué par l'IA, Thorgrim renvoie dès que deux morts-vivants sont à portée.
func test_the_ai_turns_two_undead_in_range() -> void:
	assert_object(EnemyAI.next_action(_state, _thorgrim)).is_instanceof(TurnUndeadAction)
	_skeletons[1].dead = true
	assert_object(EnemyAI.next_action(_state, _thorgrim)).is_not_instanceof(TurnUndeadAction)
