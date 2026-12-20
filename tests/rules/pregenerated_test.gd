## Les règles qu'apportent les quatre prétirés (G6.1) : Nick et Two-Weapon
## Fighting (Rollo), la main libre sans eux (Alaina), Polyvalente
## (Thorgrim), Ruse gnome (Rollo).
extends "res://tests/helpers/rules_suite.gd"

const MENTAL: Array[Abilities.Ability] = [
	Abilities.Ability.INTELLIGENCE, Abilities.Ability.WISDOM, Abilities.Ability.CHARISMA
]
const PHYSICAL: Array[Abilities.Ability] = [
	Abilities.Ability.STRENGTH, Abilities.Ability.DEXTERITY, Abilities.Ability.CONSTITUTION
]

var _hero: Combatant


## `definition` seul en (0, 0) contre des gobelins de base (40 PV) ; il joue
## le premier. Sans Savage Attacker ni Inspiration : pas de décision en
## cours de route.
func _fight(definition: CharacterDef, goblin_cells: Array[Vector2i]) -> void:
	Fixtures.remove_feature(definition, Feature.SAVAGE_ATTACKER)
	_state = Fixtures.solo_combat(Fixtures.encounter(Vector2i(10, 6), Vector2i(0, 0), goblin_cells), definition)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	var rolls: Array = [20]
	for cell in goblin_cells:
		rolls.append(1)
	_state.start(_dice(rolls))
	_hero = _state.combatants[0]
	assert_object(_state.active()).is_same(_hero)
	for goblin: Combatant in _state.combatants.slice(1):
		goblin.definition.max_hp = 40
		goblin.hp = 40


func _goblin(index: int = 0) -> Combatant:
	return _state.combatants[1 + index]


func _attack(weapon_id: StringName, rolls: Array, off_hand: bool = false) -> AttackResult:
	var action := AttackAction.new(_hero, _goblin(), _hero.definition.weapon_by_id(weapon_id))
	action.off_hand = off_hand
	for event in _run(action, rolls):
		if event is AttackRolledEvent:
			return (event as AttackRolledEvent).result
	return null


# --- Rollo : Nick et Two-Weapon Fighting ------------------------------------------


func test_rollo_holds_his_two_light_hammers() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	var hammer := _hero.definition.weapon_by_id(&"light_hammer")
	assert_array(_hero.held).contains_exactly([hammer, hammer])


func test_nick_makes_the_off_hand_attack_without_the_bonus_action() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	_attack(&"light_hammer", [15, 2])
	var off_hand := AttackAction.new(_hero, _goblin(), _hero.definition.weapon_by_id(&"light_hammer"))
	off_hand.off_hand = true
	assert_bool(off_hand.uses_nick()).is_true()
	assert_int(off_hand.cost(_state)).is_equal(Action.Cost.FREE)
	_run(off_hand, [15, 2])
	assert_bool(_state.bonus_action_used).is_false()


func test_nick_still_works_after_the_bonus_action() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	_attack(&"light_hammer", [15, 2])
	_state.bonus_action_used = true
	_attack(&"light_hammer", [15, 2], true)


func test_only_one_extra_attack_per_turn_even_with_nick() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	_attack(&"light_hammer", [15, 2])
	_attack(&"light_hammer", [15, 2], true)
	var again := AttackAction.new(_hero, _goblin(), _hero.definition.weapon_by_id(&"light_hammer"))
	again.off_hand = true
	assert_str(again.validate(_state)).is_equal(Action.NO_OFF_HAND_ATTACK)


func test_two_weapon_fighting_adds_the_modifier_to_the_off_hand_damage() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	_attack(&"light_hammer", [15, 2])
	var result := _attack(&"light_hammer", [15, 2], true)
	assert_bool(result.hit).is_true()
	# 1d4 (2) + FOR (+3).
	assert_int(result.damage).is_equal(5)


func test_the_estimate_counts_two_weapon_fighting() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(1, 0)])
	var hammer := _hero.definition.weapon_by_id(&"light_hammer")
	var estimate := AttackEstimate.of(_state, _hero, _goblin(), hammer, true)
	assert_int(estimate.damage_min).is_equal(4)
	assert_int(estimate.damage_max).is_equal(7)


# --- Alaina : la main libre sans Nick ni Two-Weapon Fighting ---------------------


func test_without_nick_the_off_hand_attack_takes_the_bonus_action() -> void:
	_fight(Fixtures.alaina_lvl1(), [Vector2i(1, 0)])
	# Raté : pas de Vex, donc ni avantage ni Attaque sournoise ensuite.
	_attack(&"shortsword", [2])
	var off_hand := AttackAction.new(_hero, _goblin(), _hero.definition.weapon_by_id(&"shortsword"))
	off_hand.off_hand = true
	assert_bool(off_hand.uses_nick()).is_false()
	assert_int(off_hand.cost(_state)).is_equal(Action.Cost.BONUS_ACTION)
	var result: AttackResult = null
	for event in _run(off_hand, [15, 2]):
		if event is AttackRolledEvent:
			result = (event as AttackRolledEvent).result
	assert_bool(_state.bonus_action_used).is_true()
	# 1d6 (2), sans le modificateur de DEX.
	assert_int(result.damage).is_equal(2)


# --- Thorgrim : Polyvalente ----------------------------------------------------------


## Thorgrim sans son bouclier : l'épée longue a l'autre main pour elle.
func _thorgrim_without_shield() -> CharacterDef:
	var definition := Fixtures.thorgrim_lvl1()
	definition.shield = null
	return definition


func test_a_versatile_weapon_deals_its_two_handed_die_with_a_free_hand() -> void:
	_fight(_thorgrim_without_shield(), [Vector2i(1, 0)])
	var longsword := _hero.definition.weapon_by_id(&"longsword")
	assert_bool(WeaponDamage.is_held_in_two_hands(_hero, longsword)).is_true()
	var estimate := AttackEstimate.of(_state, _hero, _goblin(), longsword)
	# 1d10 + FOR (+2).
	assert_int(estimate.damage_max).is_equal(12)
	var result := _attack(&"longsword", [15, 7])
	assert_int(result.damage).is_equal(9)


func test_a_versatile_weapon_with_the_other_hand_busy_deals_its_one_handed_die() -> void:
	_fight(_thorgrim_without_shield(), [Vector2i(1, 0)])
	var longsword := _hero.definition.weapon_by_id(&"longsword")
	_hero.held.append(Fixtures.dagger())
	assert_bool(WeaponDamage.is_held_in_two_hands(_hero, longsword)).is_false()
	# 1d8 + FOR (+2).
	assert_int(AttackEstimate.of(_state, _hero, _goblin(), longsword).damage_max).is_equal(10)


# --- Rollo : Ruse gnome -------------------------------------------------------------


func test_gnomish_cunning_gives_advantage_on_mental_saving_throws() -> void:
	_fight(Fixtures.rollo_lvl1(), [Vector2i(5, 0)])
	for ability: Abilities.Ability in MENTAL:
		assert_int(SavingThrows.mode(_state, _hero, ability)).is_equal(Dice.RollMode.ADVANTAGE)
	for ability: Abilities.Ability in PHYSICAL:
		assert_int(SavingThrows.mode(_state, _hero, ability)).is_equal(Dice.RollMode.NORMAL)
