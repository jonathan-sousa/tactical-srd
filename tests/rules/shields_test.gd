## Boucliers (SRD « Armor », « Shield ») : +2 à la CA, une main occupée tout
## le combat. Le symbole sacré de Thorgrim, porté sur son bouclier, fait les
## gestes de ses sorts. Le sort Bouclier a ses tests dans shield_test.
extends "res://tests/helpers/rules_suite.gd"

var _thorgrim: Combatant
var _goblin: Combatant


## Thorgrim en (2, 2), un gobelin au contact en (3, 2). Thorgrim joue
## d'abord.
func before_test() -> void:
	_start(Fixtures.thorgrim_lvl1())


func _start(definition: CharacterDef) -> void:
	var encounter := Fixtures.encounter(Vector2i(8, 6), Vector2i(2, 2), [Vector2i(3, 2)] as Array[Vector2i])
	_state = Fixtures.solo_combat(encounter, definition)
	_state.start(_dice([20, 2]))
	_thorgrim = _state.combatants[0]
	_goblin = _state.combatants[1]
	assert_object(_state.active()).is_same(_thorgrim)


func _spell(id: StringName) -> SpellDef:
	for spell in _thorgrim.definition.spells:
		if spell.id == id:
			return spell
	return null


func test_a_shield_adds_two_to_armor_class() -> void:
	# Cotte de mailles 16, bouclier +2.
	assert_int(_thorgrim.armor_class()).is_equal(18)
	assert_int(ArmorClass.of(_state, _thorgrim)).is_equal(18)
	var definition := Fixtures.thorgrim_lvl1()
	definition.shield = null
	_start(definition)
	assert_int(_thorgrim.armor_class()).is_equal(16)


func test_the_shield_spell_adds_to_the_shield() -> void:
	Effects.add_effect(_state, Effect.new(Effect.SHIELDED, _thorgrim, _thorgrim, Effect.Expiry.START_OF_SOURCE_TURN))
	assert_int(ArmorClass.of(_state, _thorgrim)).is_equal(23)


func test_a_shield_takes_a_hand() -> void:
	assert_int(_thorgrim.hand_count()).is_equal(1)
	assert_int(Grappling.free_hands(_state, _thorgrim)).is_equal(0)


func test_a_versatile_weapon_stays_one_handed_with_a_shield() -> void:
	var longsword := _thorgrim.definition.weapon_by_id(&"longsword")
	assert_str(str(WeaponDamage.dice(_thorgrim, longsword, false))).is_equal("1d8")
	var definition := Fixtures.thorgrim_lvl1()
	definition.shield = null
	_start(definition)
	assert_str(str(WeaponDamage.dice(_thorgrim, longsword, false))).is_equal("1d10")


func test_no_two_handed_weapon_with_a_shield() -> void:
	var fighter := Fixtures.bare_fighter()
	fighter.shield = Fixtures.shield_armor()
	_start(fighter)
	var greatsword := _thorgrim.definition.weapon_by_id(&"greatsword")
	var plan := Hands.for_attack(_state, _thorgrim, greatsword, Targeting.AttackKind.MELEE, true)
	assert_str(plan.reason).is_equal(Action.NO_FREE_HAND)
	assert_str(AttackAction.new(_thorgrim, _goblin, greatsword).validate(_state)).is_equal(Action.NO_FREE_HAND)


func test_the_holy_symbol_on_the_shield_performs_the_gestures() -> void:
	# Épée longue et bouclier : aucune main libre, et pourtant Thorgrim lance
	# Soins (V, S).
	var cure := _spell(&"cure_wounds")
	assert_str(CastSpellAction.cast_reason(_state, _thorgrim, cure)).is_empty()
	var definition := Fixtures.thorgrim_lvl1()
	definition.holy_symbol_on_shield = false
	_start(definition)
	cure = _spell(&"cure_wounds")
	assert_str(CastSpellAction.cast_reason(_state, _thorgrim, cure)).is_equal(Action.NO_FREE_HAND)


func test_grappling_stows_the_weapon_never_the_shield() -> void:
	var plan := Hands.for_grapple(_state, _thorgrim, true)
	assert_str(plan.reason).is_empty()
	assert_int(plan.steps.size()).is_equal(1)
	assert_int(plan.steps[0].kind).is_equal(HandStep.Kind.STOW)
	assert_str(plan.steps[0].item.id).is_equal("longsword")
