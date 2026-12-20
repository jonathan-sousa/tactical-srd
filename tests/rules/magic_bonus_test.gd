## Armes et boucliers magiques (SRD « Weapon, +1, +2, or +3 », « Shield,
## +1, +2, or +3 ») : le bonus de l'arme s'ajoute à ses jets d'attaque et
## de dégâts, celui du bouclier à la CA.
extends "res://tests/helpers/rules_suite.gd"

const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")

var _fighter: Combatant
var _goblin: Combatant


## Guerrier réduit en (2, 2), lance +1 et lance ordinaire, la lance +1 en
## main ; un gobelin au contact en (3, 2). Le Guerrier joue d'abord.
func before_test() -> void:
	var definition := Fixtures.bare_fighter()
	definition.weapons = [TreasureFixtures.spear_plus_one(), TreasureFixtures.spear()]
	var encounter := Fixtures.encounter(Vector2i(8, 6), Vector2i(2, 2), [Vector2i(3, 2)] as Array[Vector2i])
	_state = Fixtures.solo_combat(encounter, definition)
	_state.start(_dice([20, 2]))
	_fighter = _state.combatants[0]
	_goblin = _state.combatants[1]
	_goblin.hp = 40
	assert_object(_state.active()).is_same(_fighter)


func _weapon(id: StringName) -> WeaponDef:
	return _fighter.definition.weapon_by_id(id)


func test_a_magic_weapon_adds_its_bonus_to_the_attack_roll() -> void:
	# Force +3, maîtrise +2, arme +1.
	assert_int(_fighter.attack_bonus(_weapon(&"spear_plus_one"))).is_equal(6)
	assert_int(_fighter.attack_bonus(_weapon(&"spear"))).is_equal(5)


func test_a_magic_weapon_adds_its_bonus_to_the_damage() -> void:
	assert_int(WeaponDamage.modifier(_fighter, _weapon(&"spear_plus_one"), false)).is_equal(4)
	# Main libre, sans Combat à deux armes : pas de Force, mais l'arme garde
	# son bonus.
	assert_int(WeaponDamage.modifier(_fighter, _weapon(&"spear_plus_one"), true)).is_equal(1)
	# Tenue à deux mains (Polyvalente, 1d8) : 1d8 + 3 + 1.
	assert_int(AttackEstimate.of(_state, _fighter, _goblin, _weapon(&"spear_plus_one")).damage_max).is_equal(12)


func test_a_magic_weapon_hits_and_deals_its_bonus() -> void:
	# 14 + 6 = 20 contre CA 15 ; 1d8 : 5, + 3 + 1.
	var events := _run(AttackAction.new(_fighter, _goblin, _weapon(&"spear_plus_one")), [14, 5])
	var attack := _events_of(events, AttackRolledEvent)[0] as AttackRolledEvent
	assert_bool(attack.result.hit).is_true()
	assert_int(attack.result.total()).is_equal(20)
	assert_int(attack.result.damage).is_equal(9)


func test_a_magic_shield_adds_its_bonus_to_armor_class() -> void:
	var definition := Fixtures.thorgrim_lvl1()
	definition.shield = TreasureFixtures.shield_plus_one()
	# Cotte de mailles 16, bouclier +2, et +1.
	assert_int(Combatant.new(definition, Combatant.Side.PLAYER).armor_class()).is_equal(19)
