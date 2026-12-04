## Assommer plutôt que tuer (SRD « Knocking Out a Creature ») : un
## personnage qui décoche « Attaque létale » laisse à 1 PV, inconsciente, la
## créature qu'une attaque au corps à corps ferait tomber à 0 PV.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant


func _dice(values: Array) -> Dice:
	var typed: Array[int] = []
	typed.assign(values)
	return FixedDice.new(typed)


## Guerrier en (0, 0), un gobelin au contact en (1, 0) et un autre loin. Le
## Guerrier commence.
func before_test() -> void:
	var cells: Array[Vector2i] = [Vector2i(1, 0), Vector2i(11, 7)]
	_state = CombatState.create(Fixtures.encounter(Vector2i(12, 8), Vector2i(0, 0), cells), Fixtures.fighter())
	_state.start(_dice([20, 1, 1]))
	_fighter = _state.combatants[0]


func _goblin() -> Combatant:
	return _state.combatants[1]


func test_lethal_by_default() -> void:
	assert_bool(_fighter.lethal).is_true()
	_goblin().hp = 2
	# 15 + 5 touche ; 2d6 + 3 = 5 : le gobelin meurt.
	AttackAction.new(_fighter, _goblin(), _fighter.definition.weapons[0]).execute(_state, _dice([15, 1, 1]))
	assert_bool(_goblin().is_dead).is_true()


func test_non_lethal_melee_attack_knocks_out() -> void:
	SetLethalAction.new(_fighter, false).execute(_state, _dice([]))
	assert_bool(_fighter.lethal).is_false()
	_goblin().hp = 2
	var events := AttackAction.new(_fighter, _goblin(), _fighter.definition.weapons[0]).execute(
		_state, _dice([15, 1, 1])
	)
	assert_bool(_goblin().is_dead).is_false()
	assert_int(_goblin().hp).is_equal(1)
	assert_bool(_goblin().knocked_out).is_true()
	assert_bool(_goblin().is_down()).is_true()
	assert_bool(_goblin().is_dying()).is_false()
	assert_bool(Effects.has_effect(_state, _goblin(), Effect.PRONE)).is_true()
	var knocked := false
	for event: CombatEvent in events:
		if event is CombatantKnockedOutEvent:
			knocked = true
	assert_bool(knocked).is_true()


func test_a_ranged_attack_still_kills() -> void:
	SetLethalAction.new(_fighter, false).execute(_state, _dice([]))
	var far := _state.combatants[2]
	far.hp = 2
	far.position = Vector2i(4, 0)
	var javelin := Fixtures.javelin()
	_fighter.items.append(javelin)
	_fighter.quantities[javelin.id] = 3
	# Lancer à 4 cases, un gobelin au contact : désavantage, 15 et 15 ;
	# 15 + 5 touche ; 1d6 + 3 = 4.
	AttackAction.new(_fighter, far, javelin).execute(_state, _dice([15, 15, 1]))
	assert_bool(far.is_dead).is_true()


func test_damage_to_a_knocked_out_monster_kills_it() -> void:
	SetLethalAction.new(_fighter, false).execute(_state, _dice([]))
	_goblin().hp = 2
	AttackAction.new(_fighter, _goblin(), _fighter.definition.weapons[0]).execute(_state, _dice([15, 1, 1]))
	SetLethalAction.new(_fighter, true).execute(_state, _dice([]))
	HitPoints.apply_damage(_state, _goblin(), 3, DamageType.Type.SLASHING)
	assert_bool(_goblin().is_dead).is_true()
	assert_bool(_goblin().knocked_out).is_false()


func test_knocked_out_enemies_no_longer_fight() -> void:
	SetLethalAction.new(_fighter, false).execute(_state, _dice([]))
	_state.combatants[2].hp = 0
	_state.combatants[2].is_dead = true
	_goblin().hp = 1
	AttackAction.new(_fighter, _goblin(), _fighter.definition.weapons[0]).execute(_state, _dice([15, 1, 1]))
	assert_bool(_state.is_over).is_true()
	assert_int(_state.winner).is_equal(Combatant.Side.PLAYER)


func test_healing_wakes_a_knocked_out_creature() -> void:
	_goblin().knocked_out = true
	_goblin().hp = 1
	_goblin().heal(1)
	assert_bool(_goblin().knocked_out).is_false()


func test_lethal_setting_is_saved_and_recorded() -> void:
	_fighter.lethal = false
	var member := PartyMember.of(_fighter)
	var read := PartyMember.from_dict(JSON.parse_string(JSON.stringify(member.to_dict())))
	assert_bool(read.lethal).is_false()
	# Personnage d'avant le réglage, et d'avant la sauvegarde v6.
	var old := PartyMember.from_dict(
		PartyMember.upgrade_legacy(
			{"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}
		)
	)
	assert_bool(old.lethal).is_true()
	var decoded := (
		CombatRecord.decode(CombatRecord.encode(SetLethalAction.new(_fighter, false)), _fighter, _state)
		as SetLethalAction
	)
	assert_bool(decoded.lethal).is_false()
