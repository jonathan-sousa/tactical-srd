## Étincelle divine (Conduit divin du Clerc niveau 2, SRD « Divine Spark ») :
## « As a Magic action, you point your Holy Symbol at another creature you
## can see within 30 feet of yourself […] Roll 1d8 and add your Wisdom
## modifier. You either restore Hit Points to the creature equal to that
## total or force the creature to make a Constitution saving throw. On a
## failed save, the creature takes Necrotic or Radiant damage (your choice)
## equal to that total. On a successful save, the creature takes half as
## much damage (round down). » Deux utilisations ; un repos court en rend
## une, un repos long toutes.
##
## Thorgrim au niveau 2 (Sagesse 17 : +3, DD 13), Rollo à côté, un gobelin
## à 40 PV (Constitution +0) à son contact.
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")

var _thorgrim: Combatant
var _rollo: Combatant
var _goblin: Combatant


func before_test() -> void:
	_fight(LevelTwo.thorgrim_lvl2())


func _fight(thorgrim: CharacterDef) -> void:
	var starts: Array[Vector2i] = [Vector2i(2, 2), Vector2i(2, 3)]
	var encounter := Fixtures.party_encounter(Vector2i(12, 8), starts, [Vector2i(3, 2)])
	var party: Array[CharacterDef] = [thorgrim, LevelTwo.rollo_lvl2()]
	_state = CombatState.create_party(encounter, party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 10, 1]))
	_thorgrim = _state.combatants[0]
	_rollo = _state.combatants[1]
	_goblin = _state.combatants[2]
	_goblin.definition.max_hp = 40
	_goblin.hp = 40
	assert_object(_state.active()).is_same(_thorgrim)


func test_channel_divinity_has_two_uses_and_a_short_rest_regains_one() -> void:
	var feature := load("res://data/features/channel_divinity.tres") as Feature
	assert_int(feature.uses).is_equal(2)
	assert_int(feature.short_rest_regain).is_equal(1)
	assert_bool(LevelTwo.thorgrim_lvl2().has_feature(Feature.CHANNEL_DIVINITY)).is_true()
	assert_bool(Fixtures.thorgrim_lvl1().has_feature(Feature.CHANNEL_DIVINITY)).is_false()


func test_heals_an_ally() -> void:
	_rollo.hp = 5
	var events := _run(DivineSparkAction.new(_thorgrim, _rollo), [6])
	var used := events[0] as DivineSparkUsedEvent
	assert_bool(used.healing).is_true()
	assert_int(used.roll.total).is_equal(9)
	assert_int(used.amount).is_equal(9)
	assert_int(_rollo.hp).is_equal(14)
	assert_int(_thorgrim.uses_left(Feature.CHANNEL_DIVINITY)).is_equal(1)
	assert_bool(_state.action_used).is_true()


func test_wakes_a_dying_ally() -> void:
	_rollo.hp = 0
	_run(DivineSparkAction.new(_thorgrim, _rollo), [1])
	assert_int(_rollo.hp).is_equal(4)
	assert_bool(_rollo.is_down()).is_false()


## Raté (5 contre DD 13) : 6 + 3 = 9 dégâts radiants.
func test_damages_an_enemy_that_fails_its_save() -> void:
	var events := _run(DivineSparkAction.new(_thorgrim, _goblin), [6, 5])
	var used := events[0] as DivineSparkUsedEvent
	assert_bool(used.healing).is_false()
	assert_int(used.dc).is_equal(13)
	assert_int(used.damage_type).is_equal(DamageType.Type.RADIANT)
	assert_bool(_has_event(events, SavingThrowRolledEvent)).is_true()
	assert_int(_goblin.hp).is_equal(31)


## Réussi (15 contre DD 13) : la moitié de 9, arrondie en dessous.
func test_half_damage_on_a_successful_save() -> void:
	_run(DivineSparkAction.new(_thorgrim, _goblin), [6, 15])
	assert_int(_goblin.hp).is_equal(36)


## « Necrotic or Radiant damage (your choice) » : le type qui fait le plus
## de mal, radiant à égalité.
func test_necrotic_when_the_target_resists_radiant() -> void:
	_goblin.definition.damage_resistances = [DamageType.Type.RADIANT]
	var events := _run(DivineSparkAction.new(_thorgrim, _goblin), [6, 5])
	assert_int((events[0] as DivineSparkUsedEvent).damage_type).is_equal(DamageType.Type.NECROTIC)
	assert_int(_goblin.hp).is_equal(31)


func test_another_creature_within_30_feet() -> void:
	assert_str(DivineSparkAction.new(_thorgrim, _thorgrim).validate(_state)).is_equal(Action.NO_TARGET)
	_goblin.cell = Vector2i(9, 2)
	assert_str(DivineSparkAction.new(_thorgrim, _goblin).validate(_state)).is_equal(Action.TARGET_OUT_OF_RANGE)
	_goblin.cell = Vector2i(8, 2)
	assert_str(DivineSparkAction.new(_thorgrim, _goblin).validate(_state)).is_empty()


func test_takes_the_action() -> void:
	_state.action_used = true
	assert_str(DivineSparkAction.new(_thorgrim, _goblin).validate(_state)).is_equal(Action.ACTION_ALREADY_USED)


func test_two_uses() -> void:
	_run(DivineSparkAction.new(_thorgrim, _goblin), [6, 5])
	_state.action_used = false
	_run(DivineSparkAction.new(_thorgrim, _goblin), [6, 5])
	_state.action_used = false
	assert_str(DivineSparkAction.new(_thorgrim, _goblin).validate(_state)).is_equal(Action.NO_USES_LEFT)


func test_needs_channel_divinity() -> void:
	_fight(Fixtures.thorgrim_lvl1())
	assert_str(DivineSparkAction.new(_thorgrim, _goblin).validate(_state)).is_equal(Action.FEATURE_UNAVAILABLE)


## L'IA relève un allié mourant par l'Étincelle quand Mot de guérison ne
## peut plus partir (plus d'emplacement).
func test_the_ai_wakes_a_dying_ally_without_a_slot() -> void:
	_rollo.hp = 0
	while _thorgrim.uses_left(Feature.SPELLCASTING) > 0:
		_thorgrim.spend_use(Feature.SPELLCASTING)
	var step := EnemyAI.next_action(_state, _thorgrim)
	assert_object(step).is_instanceof(DivineSparkAction)
	assert_object((step as DivineSparkAction).target).is_same(_rollo)


## Le dernier ennemi tombé, Rollo mourant : le relever finit le combat.
func test_waking_the_last_dying_after_the_fight_ends_it() -> void:
	_rollo.hp = 0
	_goblin.hp = 0
	_goblin.dead = true
	_state.check_end()
	assert_bool(_state.aftermath).is_true()
	_run(DivineSparkAction.new(_thorgrim, _rollo), [1])
	assert_bool(_state.over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)
