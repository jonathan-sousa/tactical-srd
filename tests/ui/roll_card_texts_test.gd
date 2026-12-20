## Contenu de la carte de jet : les nombres de l'événement, le détail du
## bonus tiré des règles, le tampon et l'humeur lus du côté du joueur.
extends GdUnitTestSuite

const FixedDice := preload("res://tests/helpers/fixed_dice.gd")
const Fixtures := preload("res://tests/helpers/fixtures.gd")
const TestAttacks := preload("res://tests/helpers/test_attacks.gd")
const TreasureFixtures := preload("res://tests/helpers/treasure_fixtures.gd")


func _goblin_attacks(values: Array[int], mode: Dice.RollMode = Dice.RollMode.NORMAL) -> AttackResult:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	return TestAttacks.resolve(goblin, fighter, Fixtures.scimitar(), FixedDice.new(values), mode)


func _rogue() -> Combatant:
	return Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)


func _roll(natural: int) -> D20Roll:
	return D20Roll.new(Dice.RollMode.NORMAL, [natural], natural)


## Un ennemi qui touche : mauvais pour le joueur.
func test_an_enemy_hit() -> void:
	var card := RollCardTexts.attack(_goblin_attacks([14, 3]))
	assert_str(card.headline).is_equal("Gobelin guerrier attaque (Cimeterre)")
	assert_array(card.dice).is_equal([14])
	assert_str(card.against_label).is_equal("CA")
	assert_int(card.against_number).is_equal(16)
	assert_str(card.against_name).is_equal("Guerrier")
	assert_array(Array(card.bonus_lines)).is_equal(["+ 2 Dextérité", "+ 2 maîtrise"])
	assert_int(card.total).is_equal(18)
	assert_str(card.stamp).is_equal(RollCardTexts.HIT)
	assert_int(card.mood).is_equal(RollCardContent.Mood.BAD)
	assert_str(card.detail()).is_equal("5 dégâts tranchants (1d6+2 : 3 + 2).")


func test_an_enemy_miss_is_good_news() -> void:
	var card := RollCardTexts.attack(_goblin_attacks([5]))
	assert_str(card.stamp).is_equal(RollCardTexts.MISS)
	assert_int(card.mood).is_equal(RollCardContent.Mood.GOOD)
	assert_str(card.detail()).is_empty()


func test_an_enemy_critical() -> void:
	var card := RollCardTexts.attack(_goblin_attacks([20, 6, 5]))
	assert_str(card.stamp).is_equal(RollCardTexts.CRITICAL)
	assert_int(card.mood).is_equal(RollCardContent.Mood.BAD)


## Avantage : les deux dés, et celui qu'on garde.
func test_advantage_shows_both_dice() -> void:
	var card := RollCardTexts.attack(_goblin_attacks([7, 15, 3], Dice.RollMode.ADVANTAGE))
	assert_array(card.dice).is_equal([7, 15])
	assert_int(card.kept).is_equal(1)


## Se cacher : la Discrétion du Roublard, Dextérité et expertise, contre DD 15.
func test_hide_shows_the_skill_parts() -> void:
	var rogue := _rogue()
	var card := RollCardTexts.hide(HideAttemptedEvent.new(rogue, _roll(9), 7, true, null))
	assert_str(card.headline).is_equal("Roublard : Discrétion")
	assert_array(Array(card.bonus_lines)).is_equal(["+ 3 Dextérité", "+ 4 expertise"])
	assert_int(card.against_number).is_equal(Stealth.HIDE_DC)
	assert_int(card.total).is_equal(16)
	assert_str(card.stamp).is_equal(RollCardTexts.SUCCESS)
	assert_int(card.mood).is_equal(RollCardContent.Mood.GOOD)


## Un bonus que le détail des règles ne donne pas : une seule ligne, juste.
func test_a_bonus_the_parts_do_not_explain_is_one_line() -> void:
	var card := RollCardTexts.hide(HideAttemptedEvent.new(_rogue(), _roll(9), 9, true, null))
	assert_array(Array(card.bonus_lines)).is_equal(["+ 9 bonus"])


func test_a_death_save() -> void:
	var rogue := _rogue()
	rogue.death_save_failures = 1
	var card := RollCardTexts.death_save(DeathSaveRolledEvent.new(rogue, _roll(12)))
	assert_array(card.bonus_lines).is_empty()
	assert_int(card.against_number).is_equal(HitPoints.DEATH_SAVE_DC)
	assert_int(card.total).is_equal(12)
	assert_str(card.detail()).is_equal("0 réussite, 1 échec.")


## Une cible inconsciente rate d'office : pas de dé, un échec.
func test_an_automatic_failure_rolls_no_die() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var event := SavingThrowRolledEvent.new(
		goblin, Abilities.Ability.STRENGTH, null, 0, 13, false, &"grapple", _rogue()
	)
	var card := RollCardTexts.saving_throw(event)
	assert_bool(card.has_d20()).is_false()
	assert_str(card.stamp).is_equal(RollCardTexts.FAILURE)
	assert_int(card.mood).is_equal(RollCardContent.Mood.GOOD)
	assert_str(card.detail()).is_equal(RollCardTexts.AUTO_FAILED)


## Une arme magique : son bonus a sa ligne, et compte dans les dégâts.
func test_a_magic_weapon_shows_its_bonus() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	var result := TestAttacks.resolve(fighter, goblin, TreasureFixtures.spear_plus_one(), FixedDice.new([14, 4]))
	var card := RollCardTexts.attack(result)
	assert_array(Array(card.bonus_lines)).is_equal(["+ 3 Force", "+ 2 maîtrise", "+ 1 magie"])
	assert_int(card.total).is_equal(20)
	assert_str(card.detail()).is_equal("8 dégâts perforants (1d6+4 : 4 + 4).")
