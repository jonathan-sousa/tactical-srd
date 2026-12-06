## Repos court (SRD « Short Rest ») : dépenser un dé de vie pour regagner
## des PV (dé + CON, au moins 1), et Second Wind récupère une utilisation.
extends "res://tests/helpers/rules_suite.gd"


func test_a_wounded_character_spends_its_hit_die() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.hp = 3
	var result := ShortRest.take(member, fighter, _dice([6]))
	# d10 : 6, + CON 2 = 8 PV.
	assert_int(result.hit_die_roll).is_equal(6)
	assert_int(result.healed).is_equal(8)
	assert_int(member.hp).is_equal(11)
	assert_int(member.hit_dice).is_equal(0)


func test_healing_stops_at_the_maximum() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.hp = 10
	var result := ShortRest.take(member, fighter, _dice([9]))
	assert_int(result.healed).is_equal(2)
	assert_int(member.hp).is_equal(12)


func test_no_hit_die_spent_at_full_health() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	var result := ShortRest.take(member, rogue, _dice([]))
	assert_int(result.hit_die_roll).is_equal(0)
	assert_int(member.hit_dice).is_equal(1)


func test_no_hit_die_left_no_healing() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	member.hp = 2
	member.hit_dice = 0
	var result := ShortRest.take(member, rogue, _dice([]))
	assert_int(result.healed).is_equal(0)
	assert_int(member.hp).is_equal(2)


func test_rogue_uses_a_d8() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	member.hp = 1
	ShortRest.take(member, rogue, _dice([8]))
	assert_int(member.hp).is_equal(10)


## Dé de vie : dé + modificateur de Constitution, « You regain Hit Points
## equal to the total (minimum of 1 Hit Point) ». Aucune fiche du jeu n'a
## de Constitution négative : celle-ci est faite pour le test.
func test_a_hit_die_heals_at_least_one_hit_point() -> void:
	var rogue := Fixtures.rogue_lvl1()
	rogue.constitution = 6
	var member := PartyMember.fresh(rogue)
	member.hp = 2
	# d8 : 1, + CON -2 = -1 : 1 PV quand même.
	var result := ShortRest.take(member, rogue, _dice([1]))
	assert_int(result.healed).is_equal(1)
	assert_int(member.hp).is_equal(3)


func test_second_wind_regains_one_use() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.resources[Feature.SECOND_WIND] = 0
	var result := ShortRest.take(member, fighter, _dice([]))
	assert_array(result.regained).contains_exactly([fighter.feature(Feature.SECOND_WIND)])
	assert_int(member.uses_left(Feature.SECOND_WIND)).is_equal(1)
	member.resources[Feature.SECOND_WIND] = 2
	assert_array(ShortRest.take(member, fighter, _dice([])).regained).is_empty()


func test_heroic_inspiration_does_not_come_back() -> void:
	# Elle revient au repos long (trait Ingénieux de l'Humain), pas au court.
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.resources[Feature.HEROIC_INSPIRATION] = 0
	ShortRest.take(member, fighter, _dice([]))
	assert_bool(member.uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()


func test_hit_dice_are_saved_and_default_to_full() -> void:
	var member := PartyMember.fresh(Fixtures.rogue_lvl1())
	member.hit_dice = 0
	var read := PartyMember.from_dict(JSON.parse_string(JSON.stringify(member.to_dict())))
	assert_int(read.hit_dice).is_equal(0)
	# Personnage d'avant le repos court, et d'avant la sauvegarde v6.
	var old := PartyMember.from_dict(
		PartyMember.upgrade_legacy(
			{"def_id": "rogue_lvl1", "hp_current": 10, "second_wind_uses": 0, "heroic_inspiration": false}
		)
	)
	old.clamp_to(Fixtures.rogue_lvl1())
	assert_int(old.hit_dice).is_equal(1)


func test_hit_dice_survive_a_fight() -> void:
	var before := PartyMember.fresh(Fixtures.rogue_lvl1())
	before.hit_dice = 0
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	before.apply_to(rogue)
	assert_int(PartyMember.after_combat(before, rogue).hit_dice).is_equal(0)


func test_the_player_may_keep_the_hit_die() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.hp = 3
	assert_bool(ShortRest.can_spend_hit_die(member, fighter)).is_true()
	var result := ShortRest.take(member, fighter, _dice([]), false)
	assert_int(result.hit_die_roll).is_equal(0)
	assert_int(member.hp).is_equal(3)
	assert_int(member.hit_dice).is_equal(1)
