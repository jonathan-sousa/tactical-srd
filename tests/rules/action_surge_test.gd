## Fougue (Guerrier niveau 2, SRD « Action Surge ») : « On your turn, you
## can take one additional action, except the Magic action. » Une
## utilisation, rendue par un repos court ou long. Rollo au niveau 2, un
## gobelin à 40 PV à son contact.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _rollo: Combatant
var _goblin: Combatant


func before_test() -> void:
	_fight(LevelTwo.rollo_lvl2())


## Sans Savage Attacker : pas de choix entre deux jets de dégâts.
func _fight(definition: CharacterDef) -> void:
	Fixtures.remove_feature(definition, Feature.SAVAGE_ATTACKER)
	var starts: Array[Vector2i] = [Vector2i(2, 2)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(3, 2)])
	var party: Array[CharacterDef] = [definition]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 1]))
	_rollo = _state.combatants[0]
	_goblin = _state.combatants[1]
	_goblin.definition.max_hp = 40
	_goblin.hp = 40
	assert_object(_state.active()).is_same(_rollo)


func _hammer() -> WeaponDef:
	return _rollo.definition.weapon_by_id(&"light_hammer")


func _attack() -> AttackAction:
	return AttackAction.new(_rollo, _goblin, _hammer())


func test_rollo_has_action_surge_at_level_two() -> void:
	assert_bool(LevelTwo.rollo_lvl2().has_feature(Feature.ACTION_SURGE)).is_true()
	assert_bool(Fixtures.rollo_lvl1().has_feature(Feature.ACTION_SURGE)).is_false()
	assert_int(_rollo.uses_left(Feature.ACTION_SURGE)).is_equal(1)


## Elle se prend une fois l'action du tour dépensée : c'est l'action en plus.
func test_action_surge_waits_for_the_action_of_the_turn() -> void:
	assert_str(ActionSurgeAction.new(_rollo).validate(_state)).is_equal(Action.ACTION_NOT_USED)


func test_without_the_feature_there_is_no_surge() -> void:
	_fight(Fixtures.rollo_lvl1())
	_run(_attack(), [15, 3])
	assert_str(ActionSurgeAction.new(_rollo).validate(_state)).is_equal(Action.FEATURE_UNAVAILABLE)


## Une attaque, la Fougue, une seconde attaque ; plus de Fougue avant un
## repos.
func test_action_surge_gives_one_more_action() -> void:
	_run(_attack(), [15, 3])
	assert_str(_attack().validate(_state)).is_equal(Action.ACTION_ALREADY_USED)
	var events := _run(ActionSurgeAction.new(_rollo))
	assert_bool(_has_event(events, ActionSurgedEvent)).is_true()
	assert_int(_rollo.uses_left(Feature.ACTION_SURGE)).is_equal(0)
	assert_str(_attack().validate(_state)).is_empty()
	_run(_attack(), [15, 3])
	assert_str(_attack().validate(_state)).is_equal(Action.ACTION_ALREADY_USED)
	assert_str(ActionSurgeAction.new(_rollo).validate(_state)).is_equal(Action.NO_USES_LEFT)


## L'action en plus ne peut pas être l'action Magie (la baguette).
func test_the_extra_action_is_not_the_magic_action() -> void:
	var wand := Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(_rollo, wand, 1)
	_rollo.quantities[wand.id] = wand.charges
	_run(_attack(), [15, 3])
	_run(ActionSurgeAction.new(_rollo))
	var targets: Array[Combatant] = [_goblin, _goblin, _goblin]
	var magic := MagicAction.new(_rollo, wand, 1, targets)
	assert_str(magic.validate(_state)).is_equal(Action.SURGED_ACTION_NOT_MAGIC)


## Le tour suivant, l'action est de nouveau la sienne, Magie comprise.
func test_the_surge_ends_with_the_turn() -> void:
	_run(_attack(), [15, 3])
	_run(ActionSurgeAction.new(_rollo))
	assert_bool(_state.surged).is_true()
	_run(EndTurnAction.new(_rollo))
	assert_bool(_state.surged).is_false()


func test_a_short_rest_gives_it_back() -> void:
	var definition := LevelTwo.rollo_lvl2()
	var member := PartyMember.fresh(definition)
	member.resources[Feature.ACTION_SURGE] = 0
	var result := ShortRest.take(member, definition, _dice([]), false)
	assert_int(member.resources[Feature.ACTION_SURGE]).is_equal(1)
	assert_bool(result.regained.has(definition.feature(Feature.ACTION_SURGE))).is_true()


## En mode démo, Rollo prend sa Fougue dès que son action est prise et que
## son ennemi tient encore debout à sa portée.
func test_the_ai_surges_to_strike_again() -> void:
	_run(_attack(), [15, 3])
	assert_object(EnemyAI.next_action(_state, _rollo)).is_instanceof(ActionSurgeAction)
	_run(ActionSurgeAction.new(_rollo))
	assert_object(EnemyAI.next_action(_state, _rollo)).is_instanceof(AttackAction)


func test_it_is_written_and_read_back() -> void:
	var written := ActionSurgeAction.new(_rollo).to_dict()
	assert_str(written["type"]).is_equal(ActionSurgeAction.RECORD)
	assert_object(ActionSurgeAction.from_dict(_state, _rollo, written)).is_instanceof(ActionSurgeAction)
