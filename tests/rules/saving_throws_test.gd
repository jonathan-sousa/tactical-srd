## Jets de sauvegarde des six caractéristiques (SRD 5.2.1 « Saving
## Throws ») : d20 + modificateur, + maîtrise si le jet est maîtrisé, contre
## un DD. Inconscient : échec automatique en Force et en Dextérité
## seulement (condition Unconscious).
extends "res://tests/helpers/rules_suite.gd"

const ALL_ABILITIES: Array[Abilities.Ability] = [
	Abilities.Ability.STRENGTH,
	Abilities.Ability.DEXTERITY,
	Abilities.Ability.CONSTITUTION,
	Abilities.Ability.INTELLIGENCE,
	Abilities.Ability.WISDOM,
	Abilities.Ability.CHARISMA,
]

var _fighter: Combatant
var _sorcerer: Combatant


## Guerrier et Ensorceleur, un gobelin au loin.
func _fight() -> void:
	var starts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 2)]
	var goblins: Array[Vector2i] = [Vector2i(8, 2)]
	var fighter := Fixtures.fighter_lvl1()
	Fixtures.remove_feature(fighter, Feature.SAVAGE_ATTACKER)
	Fixtures.remove_feature(fighter, Feature.HEROIC_INSPIRATION)
	var party: Array[CharacterDef] = [fighter, Fixtures.sorcerer_lvl1()]
	_state = CombatState.create_party(Fixtures.party_encounter(Vector2i(12, 8), starts, goblins), party)
	_state.inspiration_offer = CombatState.InspirationOffer.NEVER
	_state.start(_dice([20, 2, 2]))
	_fighter = _state.combatants[0]
	_sorcerer = _state.combatants[1]


## Jette la sauvegarde avec ce d20 ; rend l'événement et la réussite vue par
## la suite.
func _save(who: Combatant, ability: Abilities.Ability, dc: int, d20: int) -> Array:
	var outcome: Array[bool] = []
	var then := func(success: bool, _next_dice: Dice) -> Array[CombatEvent]:
		outcome.append(success)
		return []
	var dice := _dice([d20] if d20 > 0 else [])
	var events := SavingThrows.roll(_state, who, ability, dc, &"test", _fighter, then, dice)
	assert_int(dice.remaining()).is_equal(0)
	return [events[0] as SavingThrowRolledEvent, outcome[0]]


func test_each_ability_adds_its_own_bonus() -> void:
	_fight()
	for ability in ALL_ABILITIES:
		var result := _save(_sorcerer, ability, 12, 10)
		var event := result[0] as SavingThrowRolledEvent
		assert_int(event.ability).is_equal(ability)
		assert_int(event.bonus).is_equal(_sorcerer.definition.saving_throw_bonus(ability))
		assert_int(event.total()).is_equal(10 + event.bonus)
		assert_bool(result[1] as bool).is_equal(event.total() >= 12)


func test_proficient_saves_add_the_proficiency_bonus() -> void:
	_fight()
	# Ensorceleur : Constitution 14 (+2) et Charisme 15 (+2), maîtrisés (+2).
	assert_int(SavingThrows.bonus(_sorcerer, Abilities.Ability.CONSTITUTION)).is_equal(4)
	assert_int(SavingThrows.bonus(_sorcerer, Abilities.Ability.CHARISMA)).is_equal(4)
	# Sagesse 12 (+1), non maîtrisée.
	assert_int(SavingThrows.bonus(_sorcerer, Abilities.Ability.WISDOM)).is_equal(1)


func test_an_unconscious_creature_still_rolls_its_mental_saves() -> void:
	_fight()
	HitPoints.apply_damage(_state, _sorcerer, _sorcerer.hp, DamageType.Type.SLASHING)
	assert_bool(_sorcerer.is_down()).is_true()
	var strength := _save(_sorcerer, Abilities.Ability.STRENGTH, 5, 0)
	assert_bool((strength[0] as SavingThrowRolledEvent).auto_failed).is_true()
	assert_bool(strength[1] as bool).is_false()
	var wisdom := _save(_sorcerer, Abilities.Ability.WISDOM, 5, 15)
	assert_bool((wisdom[0] as SavingThrowRolledEvent).auto_failed).is_false()
	assert_bool(wisdom[1] as bool).is_true()
