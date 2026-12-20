## Résistance, vulnérabilité et immunité aux types de dégâts (SRD 5.2.1) :
## moitié arrondie en bas, double, rien ; la résistance avant la
## vulnérabilité. Thorgrim (Résistance naine) résiste au poison.
extends "res://tests/helpers/rules_suite.gd"

var _goblin: Combatant


func before_test() -> void:
	_state = Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 4), Vector2i(0, 0), [Vector2i(1, 0)] as Array[Vector2i]), Fixtures.fighter_lvl1()
	)
	_state.start(_dice([20, 1]))
	_goblin = _state.combatants[1]
	_goblin.definition = _goblin.definition.duplicate() as CharacterDef
	_goblin.definition.max_hp = 40
	_goblin.hp = 40


func _hit(amount: int, type: DamageType.Type) -> DamageDealtEvent:
	return HitPoints.apply_damage(_state, _goblin, amount, type)[0] as DamageDealtEvent


func test_resistance_halves_rounding_down() -> void:
	_goblin.definition.damage_resistances = [DamageType.Type.FIRE]
	var dealt := _hit(7, DamageType.Type.FIRE)
	assert_int(_goblin.hp).is_equal(37)
	assert_int(dealt.amount).is_equal(3)
	assert_int(dealt.rolled).is_equal(7)
	assert_int(dealt.defense).is_equal(DamageDefenses.Defense.RESISTANT)
	# Un autre type passe en entier.
	assert_int(_hit(7, DamageType.Type.COLD).amount).is_equal(7)


func test_vulnerability_doubles() -> void:
	_goblin.definition.damage_vulnerabilities = [DamageType.Type.BLUDGEONING]
	assert_int(_hit(5, DamageType.Type.BLUDGEONING).amount).is_equal(10)
	assert_int(_goblin.hp).is_equal(30)


func test_resistance_comes_before_vulnerability() -> void:
	_goblin.definition.damage_resistances = [DamageType.Type.FIRE]
	_goblin.definition.damage_vulnerabilities = [DamageType.Type.FIRE]
	# 7 : moitié 3, puis double 6 (pas 7).
	assert_int(_hit(7, DamageType.Type.FIRE).amount).is_equal(6)


func test_immunity_ignores_the_damage() -> void:
	_goblin.definition.damage_immunities = [DamageType.Type.POISON]
	var events := HitPoints.apply_damage(_state, _goblin, 99, DamageType.Type.POISON)
	assert_int(_goblin.hp).is_equal(40)
	assert_int(events.size()).is_equal(1)
	assert_int((events[0] as DamageDealtEvent).defense).is_equal(DamageDefenses.Defense.IMMUNE)


## Ce que la cible subit vraiment décide de la chute : 30 de feu sur 20 PV,
## divisés par deux, la laissent debout.
func test_only_the_damage_taken_counts() -> void:
	_goblin.hp = 20
	_goblin.definition.damage_resistances = [DamageType.Type.FIRE]
	_hit(30, DamageType.Type.FIRE)
	assert_int(_goblin.hp).is_equal(5)
	assert_bool(_goblin.dead).is_false()


func test_thorgrim_resists_poison() -> void:
	var state := Fixtures.solo_combat(
		Fixtures.encounter(Vector2i(8, 4), Vector2i(0, 0), [Vector2i(4, 0)] as Array[Vector2i]),
		Fixtures.thorgrim_lvl1()
	)
	state.start(_dice([20, 1]))
	var thorgrim := state.combatants[0]
	assert_int(DamageDefenses.of(thorgrim, DamageType.Type.POISON)).is_equal(DamageDefenses.Defense.RESISTANT)
	HitPoints.apply_damage(state, thorgrim, 5, DamageType.Type.POISON)
	assert_int(thorgrim.hp).is_equal(thorgrim.definition.max_hp - 2)
