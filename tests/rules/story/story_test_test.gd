## Test d20 hors combat (StoryTest) : test de compétence ou jet de
## sauvegarde, le même jet qu'en combat, avec la Chance du Halfelin,
## l'Inspiration héroïque et, pour un test de compétence, l'aide d'un allié.
extends "res://tests/helpers/rules_suite.gd"

## Cas de parité : personnage, compétence, DD, dés. Chacun se joue par le
## chemin du combat et par celui du récit, toutes les questions répondues
## comme le jeu le ferait à la place du joueur.
const PARITY_CASES: Array[Array] = [
	[&"fighter", CharacterDef.ATHLETICS, 12, [15]],
	[&"fighter", CharacterDef.ATHLETICS, 12, [4, 17]],
	[&"fighter", CharacterDef.STEALTH, 12, [14, 6, 19]],
	[&"fighter", CharacterDef.STEALTH, 12, [14, 16]],
	[&"rogue", CharacterDef.STEALTH, 15, [1, 12]],
	[&"rogue", CharacterDef.STEALTH, 15, [1, 1]],
	[&"rogue", CharacterDef.ARCANA, 15, [8]],
]


func _member(definition: CharacterDef) -> PartyMember:
	return PartyMember.fresh(definition)


func _inspiration(member: PartyMember) -> int:
	return member.resources.get(Feature.HEROIC_INSPIRATION, 0)


func test_the_bonus_is_the_skill_bonus_of_the_sheet() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var check := StoryTest.skill_check(_member(fighter), fighter, CharacterDef.ATHLETICS, 12, false, _dice([9]))
	assert_int(check.test.bonus).is_equal(fighter.skill_bonus(CharacterDef.ATHLETICS))
	assert_int(check.test.total()).is_equal(9 + fighter.skill_bonus(CharacterDef.ATHLETICS))
	assert_array(check.bonus_parts).is_equal(fighter.skill_bonus_parts(CharacterDef.ATHLETICS))
	assert_bool(check.is_done()).is_true()
	assert_bool(check.is_success()).is_equal(check.test.total() >= 12)


func test_a_hindering_armor_gives_disadvantage_on_stealth() -> void:
	var fighter := Fixtures.fighter_lvl1()
	assert_int(StoryTest.roll_mode(fighter, CharacterDef.STEALTH, false)).is_equal(Dice.RollMode.DISADVANTAGE)
	assert_int(StoryTest.roll_mode(fighter, CharacterDef.ATHLETICS, false)).is_equal(Dice.RollMode.NORMAL)
	var rogue := Fixtures.rogue_lvl1()
	assert_int(StoryTest.roll_mode(rogue, CharacterDef.STEALTH, false)).is_equal(Dice.RollMode.NORMAL)


## Aider (SRD « Assist an Ability Check ») : l'avantage, qui annule un
## désavantage.
func test_help_gives_advantage_and_cancels_disadvantage() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var rogue := Fixtures.rogue_lvl1()
	assert_int(StoryTest.roll_mode(rogue, CharacterDef.ARCANA, true)).is_equal(Dice.RollMode.ADVANTAGE)
	assert_int(StoryTest.roll_mode(fighter, CharacterDef.STEALTH, true)).is_equal(Dice.RollMode.NORMAL)
	var check := StoryTest.skill_check(_member(rogue), rogue, CharacterDef.ARCANA, 10, true, _dice([3, 16]))
	assert_int(check.test.roll.natural).is_equal(16)


## Seul un allié qui maîtrise la compétence peut aider.
func test_only_a_proficient_ally_can_help() -> void:
	var fighter := Fixtures.fighter_lvl1()
	assert_bool(StoryTest.can_help(fighter, CharacterDef.ATHLETICS)).is_true()
	assert_bool(StoryTest.can_help(fighter, CharacterDef.ARCANA)).is_false()


func test_the_success_chance_counts_armor_and_help() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var bonus := fighter.skill_bonus(CharacterDef.STEALTH)
	assert_float(StoryTest.success_chance(fighter, CharacterDef.STEALTH, 12, false)).is_equal(
		D20Test.success_chance(bonus, 12, Dice.RollMode.DISADVANTAGE)
	)
	assert_float(StoryTest.success_chance(fighter, CharacterDef.STEALTH, 12, true)).is_equal(
		D20Test.success_chance(bonus, 12, Dice.RollMode.NORMAL)
	)


func test_a_one_asks_for_the_halfling_luck() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var check := StoryTest.skill_check(_member(rogue), rogue, CharacterDef.STEALTH, 15, false, _dice([1]))
	assert_int(check.question).is_equal(StoryTest.Question.LUCK)
	assert_bool(check.is_done()).is_false()
	check.answer(true, _dice([18]))
	assert_int(check.test.roll.natural).is_equal(18)
	assert_bool(check.test.is_lucky()).is_true()
	assert_bool(check.is_done()).is_true()


func test_a_declined_luck_keeps_the_one() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var check := StoryTest.skill_check(_member(rogue), rogue, CharacterDef.STEALTH, 15, false, _dice([1]))
	check.answer(false, _dice([]))
	assert_int(check.test.roll.natural).is_equal(1)
	assert_bool(check.is_done()).is_true()
	assert_bool(check.is_success()).is_false()


## Un 1 que l'avantage écarte ne change rien : pas de question.
func test_no_luck_on_a_one_that_advantage_discards() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var check := StoryTest.skill_check(_member(rogue), rogue, CharacterDef.ARCANA, 10, true, _dice([1, 14]))
	assert_bool(check.is_done()).is_true()
	assert_int(check.test.roll.natural).is_equal(14)


func test_a_failure_asks_for_heroic_inspiration_and_spends_it() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := _member(fighter)
	assert_int(_inspiration(member)).is_equal(1)
	var check := StoryTest.skill_check(member, fighter, CharacterDef.ATHLETICS, 15, false, _dice([4]))
	assert_int(check.question).is_equal(StoryTest.Question.INSPIRATION)
	check.answer(true, _dice([17]))
	assert_int(check.test.roll.natural).is_equal(17)
	assert_bool(check.is_success()).is_true()
	assert_int(_inspiration(member)).is_equal(0)
	assert_bool(check.is_done()).is_true()


func test_a_declined_inspiration_is_kept() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := _member(fighter)
	var check := StoryTest.skill_check(member, fighter, CharacterDef.ATHLETICS, 15, false, _dice([4]))
	check.answer(false, _dice([]))
	assert_bool(check.is_done()).is_true()
	assert_bool(check.is_success()).is_false()
	assert_int(_inspiration(member)).is_equal(1)


func test_a_success_or_no_inspiration_asks_nothing() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var check := StoryTest.skill_check(_member(fighter), fighter, CharacterDef.ATHLETICS, 10, false, _dice([18]))
	assert_bool(check.is_done()).is_true()
	var spent := _member(fighter)
	spent.resources[Feature.HEROIC_INSPIRATION] = 0
	check = StoryTest.skill_check(spent, fighter, CharacterDef.ATHLETICS, 15, false, _dice([4]))
	assert_bool(check.is_done()).is_true()
	assert_bool(check.is_success()).is_false()


## Le jeu répond comme en combat : relancer un 1, relancer un échec.
func test_the_automatic_answer_is_yes() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var check := StoryTest.skill_check(_member(rogue), rogue, CharacterDef.STEALTH, 15, false, _dice([1]))
	assert_bool(check.automatic_answer()).is_true()


## Les mêmes dés, par le chemin du combat (D20Tests et ses fenêtres) et par
## celui du récit, donnent le même dé, le même total et la même issue, et
## dépensent la même Inspiration.
func test_the_story_rolls_like_the_combat() -> void:
	for case: Array in PARITY_CASES:
		var definition := Fixtures.fighter_lvl1() if case[0] == &"fighter" else Fixtures.rogue_lvl1()
		var skill: StringName = case[1]
		var dc: int = case[2]
		var label := "%s %s %s" % [case[0], skill, case[3]]
		var fought := _combat_check(definition, skill, dc, case[3])
		var member := _member(definition)
		var dice := _dice(case[3])
		var check := StoryTest.skill_check(member, definition, skill, dc, false, dice)
		while not check.is_done():
			check.answer(check.automatic_answer(), dice)
		assert_int(dice.remaining()).override_failure_message(label).is_equal(0)
		var combatant: Combatant = fought[1]
		var test: D20Test = fought[0]
		assert_array(check.test.roll.rolls).override_failure_message(label).is_equal(test.roll.rolls)
		assert_int(check.test.total()).override_failure_message(label).is_equal(test.total())
		assert_bool(check.is_success()).override_failure_message(label).is_equal(test.is_success())
		assert_bool(check.test.is_lucky()).override_failure_message(label).is_equal(test.is_lucky())
		assert_int(_inspiration(member)).override_failure_message(label).is_equal(
			combatant.uses_left(Feature.HEROIC_INSPIRATION)
		)


## Le même test en combat : [le test une fois fini, le combattant].
func _combat_check(definition: CharacterDef, skill: StringName, dc: int, rolls: Array) -> Array:
	var encounter := Fixtures.encounter(Vector2i(8, 8), Vector2i(0, 0), [Vector2i(5, 5)])
	_state = Fixtures.solo_combat(encounter, definition)
	var combatant := _state.combatants[0]
	var mode := StoryTest.roll_mode(definition, skill, false)
	var test := D20Test.new(combatant, D20Test.Kind.ABILITY_CHECK, skill, mode, definition.skill_bonus(skill), dc)
	test.finish = func(_rolled: D20Test, _dice: Dice) -> Array[CombatEvent]: return []
	var dice := _dice(rolls)
	D20Tests.roll(_state, test, dice)
	while _state.pending != null:
		_state.pending.automatic_answer().execute(_state, dice)
	assert_int(dice.remaining()).is_equal(0)
	return [test, combatant]


# --- Jets de sauvegarde ----------------------------------------------------------


## Bonus de sauvegarde de la fiche : la Roublarde maîtrise la Dextérité
## (+3 +2), le Guerrier non (+1).
func test_a_saving_throw_takes_the_saving_throw_bonus_of_the_sheet() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var save := StoryTest.saving_throw(_member(rogue), rogue, Abilities.Ability.DEXTERITY, 12, _dice([7]))
	assert_int(save.test.kind).is_equal(D20Test.Kind.SAVING_THROW)
	assert_str(save.test.label).is_equal(D20Test.DEXTERITY_SAVE)
	assert_int(save.test.bonus).is_equal(5)
	assert_bool(save.is_success()).is_true()
	var fighter := Fixtures.fighter_lvl1()
	save = StoryTest.saving_throw(_member(fighter), fighter, Abilities.Ability.DEXTERITY, 12, _dice([10]))
	assert_int(save.test.bonus).is_equal(1)
	assert_int(save.test.mode).is_equal(Dice.RollMode.NORMAL)


func test_every_ability_has_its_saving_throw() -> void:
	var fighter := Fixtures.fighter_lvl1()
	for ability: Abilities.Ability in Abilities.Ability.values():
		var save := StoryTest.saving_throw(_member(fighter), fighter, ability, 10, _dice([10]))
		assert_int(save.test.bonus).is_equal(fighter.saving_throw_bonus(ability))
		assert_str(save.test.label).is_equal(D20Test.SAVE_LABELS[ability])


## La Chance du Halfelin et l'Inspiration héroïque valent pour tout jet de
## d20, sauvegardes comprises.
func test_luck_and_inspiration_apply_to_a_saving_throw() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var save := StoryTest.saving_throw(_member(rogue), rogue, Abilities.Ability.STRENGTH, 15, _dice([1]))
	assert_int(save.question).is_equal(StoryTest.Question.LUCK)
	var fighter := Fixtures.fighter_lvl1()
	var member := _member(fighter)
	save = StoryTest.saving_throw(member, fighter, Abilities.Ability.DEXTERITY, 15, _dice([4]))
	assert_int(save.question).is_equal(StoryTest.Question.INSPIRATION)
	save.answer(true, _dice([18]))
	assert_bool(save.is_success()).is_true()
	assert_int(_inspiration(member)).is_equal(0)
