## Potion de soins (SRD « Potion of Healing ») : par l'action bonus, on la
## boit ou on la fait boire à une créature à 5 ft, qui regagne 2d4 + 2 PV.
## Bue, elle ne revient pas.
extends "res://tests/helpers/rules_suite.gd"

const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")

var _thorgrim: Combatant
var _fighter: Combatant
var _rogue: Combatant
var _potion: PotionDef


## Thorgrim en (2, 2) avec deux potions, le Guerrier au contact en (3, 2),
## la Roublarde loin en (6, 2) ; un gobelin en (10, 6). Thorgrim joue
## d'abord.
func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(6, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(10, 6)] as Array[Vector2i])
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var rogue := Fixtures.rogue_lvl1()
	Fixtures.remove_feature(rogue, Feature.ALERT)
	var party: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), fighter, rogue]
	_state = CombatState.create_party(encounter, party)
	_state.start(_dice([20, 15, 10, 2]))
	_thorgrim = _state.combatants[0]
	_fighter = _state.combatants[1]
	_rogue = _state.combatants[2]
	_potion = TreasureFixtures.potion_of_healing()
	Inventory.keep_found(_thorgrim, _potion, 2)
	assert_object(_state.active()).is_same(_thorgrim)


func test_drinking_a_potion_heals_two_d4_plus_two_as_a_bonus_action() -> void:
	_thorgrim.hp = 1
	assert_int(PotionAction.new(_thorgrim, _potion, _thorgrim).cost(_state)).is_equal(Action.Cost.BONUS_ACTION)
	var events := _run(PotionAction.new(_thorgrim, _potion, _thorgrim), [2, 3])
	var drunk := _events_of(events, PotionDrunkEvent)[0] as PotionDrunkEvent
	assert_int(drunk.amount).is_equal(7)
	assert_int(_thorgrim.hp).is_equal(8)
	assert_int(drunk.left).is_equal(1)
	assert_bool(_state.bonus_action_used).is_true()
	assert_bool(_state.action_used).is_false()


func test_a_potion_given_to_a_dying_ally_wakes_it() -> void:
	_fighter.hp = 0
	assert_bool(_fighter.is_dying()).is_true()
	var events := _run(PotionAction.new(_thorgrim, _potion, _fighter), [1, 1])
	var drunk := _events_of(events, PotionDrunkEvent)[0] as PotionDrunkEvent
	assert_int(_fighter.hp).is_equal(4)
	assert_bool(drunk.woke()).is_true()
	assert_bool(_fighter.is_dying()).is_false()


## Plus d'ennemi debout, le Guerrier mourant : la potion qui le relève finit
## le combat.
func test_a_potion_that_wakes_the_last_dying_after_the_fight_ends_it() -> void:
	_fighter.hp = 0
	var goblin := _state.combatants[3]
	goblin.hp = 0
	goblin.dead = true
	_state.check_end()
	assert_bool(_state.aftermath).is_true()
	_run(PotionAction.new(_thorgrim, _potion, _fighter), [1, 1])
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


func test_a_potion_reaches_no_farther_than_five_feet() -> void:
	var action := PotionAction.new(_thorgrim, _potion, _rogue)
	assert_str(action.validate(_state)).is_equal(Action.TARGET_OUT_OF_REACH)


func test_a_potion_needs_the_bonus_action() -> void:
	_state.bonus_action_used = true
	var action := PotionAction.new(_thorgrim, _potion, _thorgrim)
	assert_str(action.validate(_state)).is_equal(Action.BONUS_ACTION_ALREADY_USED)


func test_the_last_potion_is_gone() -> void:
	_thorgrim.quantities[_potion.id] = 1
	_run(PotionAction.new(_thorgrim, _potion, _thorgrim), [1, 1])
	assert_object(PotionAction.potion_of(_thorgrim)).is_null()
	assert_bool(SituationalActions.applies(_state, _thorgrim, PotionAction.ID)).is_false()
	_state.bonus_action_used = false
	var again := PotionAction.new(_thorgrim, _potion, _thorgrim)
	assert_str(again.validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_a_drunk_potion_does_not_come_back() -> void:
	assert_bool(SituationalActions.applies(_state, _thorgrim, PotionAction.ID)).is_true()
	_run(PotionAction.new(_thorgrim, _potion, _thorgrim), [1, 1])
	assert_int(PartyMember.of(_thorgrim).extra_items[_potion.id]).is_equal(1)
	_state.bonus_action_used = false
	_run(PotionAction.new(_thorgrim, _potion, _thorgrim), [1, 1])
	assert_bool(PartyMember.of(_thorgrim).extra_items.has(_potion.id)).is_false()


func test_potions_found_in_the_story_add_up() -> void:
	var member := PartyMember.fresh(Fixtures.thorgrim_lvl1())
	member.receive(_potion)
	member.receive(_potion)
	assert_int(member.extra_items[_potion.id]).is_equal(2)


func test_a_potion_is_recorded() -> void:
	var entry: Dictionary = JSON.parse_string(JSON.stringify(PotionAction.new(_thorgrim, _potion, _fighter).to_dict()))
	var decoded := CombatRecord.action_from_dict(_state, _thorgrim, entry) as PotionAction
	assert_object(decoded).is_not_null()
	assert_object(decoded.target).is_same(_fighter)
	assert_str(decoded.potion.id).is_equal("potion_of_healing")
