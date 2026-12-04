## Règles de déroulement d'une attaque (AttackSequence) testées une à une :
## assommer plutôt que tuer, critique automatique sur une cible
## inconsciente, Great Weapon Fighting, Attaque sournoise.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")

var _state: CombatState
var _fighter: Combatant
var _rogue: Combatant
var _goblin: Combatant


## Guerrier en (0, 0), Roublard en (0, 2), gobelin en (1, 1) : au contact
## des deux.
func before_test() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var goblins: Array[Vector2i] = [Vector2i(1, 1)]
	var party: Array[CharacterDef] = [Fixtures.full_fighter(), Fixtures.rogue()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(8, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_fighter = _state.combatants[0]
	_rogue = _state.combatants[1]
	_goblin = _state.combatants[2]


func _result(attacker: Combatant, weapon: WeaponDef, is_ranged: bool) -> AttackResult:
	var result := AttackResult.new()
	result.attacker = attacker
	result.target = _goblin
	result.weapon = weapon
	result.is_ranged = is_ranged
	return result


func test_a_non_lethal_melee_attack_knocks_out() -> void:
	var greatsword := _fighter.weapon_by_id(&"greatsword")
	assert_bool(AttackSequence.knocks_out(_result(_fighter, greatsword, false))).is_false()
	_fighter.lethal = false
	assert_bool(AttackSequence.knocks_out(_result(_fighter, greatsword, false))).is_true()
	# « with a melee attack » : à distance, on tue quand même.
	assert_bool(AttackSequence.knocks_out(_result(_fighter, greatsword, true))).is_false()


func test_a_hit_on_an_unconscious_target_within_5_feet_is_critical() -> void:
	assert_bool(AttackSequence.critical_on_hit(_fighter, _goblin)).is_false()
	_goblin.hp = 0
	assert_bool(AttackSequence.critical_on_hit(_fighter, _goblin)).is_true()
	_goblin.position = Vector2i(3, 0)
	assert_bool(AttackSequence.critical_on_hit(_fighter, _goblin)).is_false()


func test_great_weapon_fighting_needs_a_two_handed_melee_weapon() -> void:
	var greatsword := _fighter.weapon_by_id(&"greatsword")
	var javelin := _fighter.weapon_by_id(&"javelin")
	assert_bool(AttackSequence.uses_great_weapon_fighting(_fighter, greatsword, false)).is_true()
	assert_bool(AttackSequence.uses_great_weapon_fighting(_fighter, greatsword, true)).is_false()
	assert_bool(AttackSequence.uses_great_weapon_fighting(_fighter, javelin, false)).is_false()
	# Le Roublard n'a pas ce style de combat.
	assert_bool(AttackSequence.uses_great_weapon_fighting(_rogue, greatsword, false)).is_false()


func test_sneak_attack_needs_finesse_and_advantage_or_an_ally_nearby() -> void:
	var shortsword := _rogue.weapon_by_id(&"shortsword")
	var normal := Dice.RollMode.NORMAL
	# Le Guerrier, debout au contact du gobelin, suffit.
	assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, shortsword, normal)).is_true()
	# Avec le désavantage, jamais.
	var disadvantage := Dice.RollMode.DISADVANTAGE
	assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, shortsword, disadvantage)).is_false()
	# Allié à terre : il faut l'avantage.
	_fighter.hp = 0
	assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, shortsword, normal)).is_false()
	var advantage := Dice.RollMode.ADVANTAGE
	assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, shortsword, advantage)).is_true()
	# Une fois par tour.
	_rogue.turn_uses[Feature.SNEAK_ATTACK] = _state.turn_count
	assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, shortsword, advantage)).is_false()


func test_sneak_attack_needs_a_finesse_or_ranged_weapon() -> void:
	var greatsword := Fixtures.greatsword()
	(
		assert_bool(AttackSequence.sneak_attack_applies(_state, _rogue, _goblin, greatsword, Dice.RollMode.ADVANTAGE))
		. is_false()
	)
	# Le Guerrier n'a pas d'Attaque sournoise.
	var shortsword := Fixtures.shortsword()
	(
		assert_bool(AttackSequence.sneak_attack_applies(_state, _fighter, _goblin, shortsword, Dice.RollMode.ADVANTAGE))
		. is_false()
	)
