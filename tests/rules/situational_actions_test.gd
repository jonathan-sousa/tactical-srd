## Actions de situation : elles ne sont proposées que quand la situation s'y
## prête (un ennemi caché à chercher, une arme à portée de main, être à
## terre, une baguette, une prise à rompre ou à lâcher).
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _goblin: Combatant


func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0)]
	var goblins: Array[Vector2i] = [Vector2i(1, 0)]
	var fighter := Fixtures.fighter_lvl1()
	var party: Array[CharacterDef] = [fighter]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(8, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 1]))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


func _applies(id: StringName) -> bool:
	return SituationalActions.applies(_state, _fighter, id)


func test_nothing_situational_at_the_start() -> void:
	for id: StringName in [
		SearchAction.ID,
		InteractAction.PICK_UP_ID,
		StandUpAction.ID,
		MagicAction.ID,
		EscapeGrappleAction.ID,
		ReleaseGrappleAction.ID,
	]:
		assert_bool(_applies(id)).override_failure_message("Proposée : %s" % id).is_false()


func test_other_actions_are_always_offered() -> void:
	assert_bool(_applies(StandardAction.DASH)).is_true()


func test_search_needs_a_hidden_enemy() -> void:
	Effects.add_effect(_state, Effect.new(Effect.HIDDEN, _goblin, _goblin, Effect.Expiry.UNTIL_REMOVED, 15))
	assert_bool(_applies(SearchAction.ID)).is_true()


func test_pick_up_needs_a_weapon_within_reach() -> void:
	var dagger := Combatant.new(Fixtures.goblin_minion(), Combatant.Side.ENEMY, Vector2i(7, 7)).weapon_by_id(&"dagger")
	_state.ground.append(GroundItem.new(dagger, Vector2i(0, 1), null))
	assert_bool(_applies(InteractAction.PICK_UP_ID)).is_true()


func test_stand_up_needs_to_be_prone() -> void:
	Effects.add_effect(_state, Effect.new(Effect.PRONE, _fighter, _fighter, Effect.Expiry.UNTIL_REMOVED))
	assert_bool(_applies(StandUpAction.ID)).is_true()


func test_magic_needs_a_wand() -> void:
	Inventory.keep_found(_fighter, Fixtures.wand_of_magic_missiles(), 1)
	assert_bool(_applies(MagicAction.ID)).is_true()


func test_grapples_offer_escape_and_release() -> void:
	Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, _fighter, _goblin, Effect.Expiry.UNTIL_REMOVED))
	assert_bool(_applies(EscapeGrappleAction.ID)).is_true()
	assert_bool(_applies(ReleaseGrappleAction.ID)).is_false()
	Effects.add_effect(_state, Effect.new(Effect.GRAPPLED, _goblin, _fighter, Effect.Expiry.UNTIL_REMOVED))
	assert_bool(_applies(ReleaseGrappleAction.ID)).is_true()
