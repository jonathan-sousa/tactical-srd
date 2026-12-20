## Repos long (SRD « Long Rest ») : tous les PV, tous les dés de vie, toutes
## les utilisations des capacités ; l'aube qui l'accompagne recharge la
## baguette (1d6+1 charges, jamais plus de 7).
extends "res://tests/helpers/rules_suite.gd"

const WAND := &"wand_of_magic_missiles"


func test_everything_comes_back() -> void:
	var fighter := Fixtures.fighter_lvl1()
	var member := PartyMember.fresh(fighter)
	member.hp = 3
	member.hit_dice = 0
	member.resources[Feature.SECOND_WIND] = 0
	member.resources[Feature.HEROIC_INSPIRATION] = 0
	var result := LongRest.take(member, fighter, _dice([]))
	assert_int(member.hp).is_equal(fighter.max_hp)
	assert_int(result.healed).is_equal(fighter.max_hp - 3)
	assert_int(member.hit_dice).is_equal(fighter.level)
	assert_int(member.resources[Feature.SECOND_WIND]).is_equal(fighter.feature(Feature.SECOND_WIND).uses)
	assert_int(member.resources[Feature.HEROIC_INSPIRATION]).is_equal(1)
	var regained: Array[StringName] = []
	for feature in result.regained:
		regained.append(feature.id)
	assert_array(regained).contains_exactly_in_any_order([Feature.SECOND_WIND, Feature.HEROIC_INSPIRATION])


func test_a_rested_character_needs_nothing() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	var result := LongRest.take(member, rogue, _dice([]))
	assert_int(result.healed).is_equal(0)
	assert_array(result.regained).is_empty()
	assert_dict(result.recharged).is_empty()


## « The wand regains 1d6 + 1 expended charges daily at dawn. »
func test_the_wand_regains_charges_at_dawn() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	member.receive(Fixtures.wand_of_magic_missiles())
	member.item_charges[WAND] = 1
	var result := LongRest.take(member, rogue, _dice([3]))
	assert_int(member.item_charges[WAND]).is_equal(5)
	assert_int(result.recharged[WAND]).is_equal(4)


func test_the_wand_never_holds_more_than_its_charges() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	member.receive(Fixtures.wand_of_magic_missiles())
	member.item_charges[WAND] = 5
	var result := LongRest.take(member, rogue, _dice([6]))
	assert_int(member.item_charges[WAND]).is_equal(7)
	assert_int(result.recharged[WAND]).is_equal(2)


## Pas de jet pour une baguette pleine (FixedDice échoue sur un dé non lancé).
func test_a_full_wand_rolls_nothing() -> void:
	var rogue := Fixtures.rogue_lvl1()
	var member := PartyMember.fresh(rogue)
	member.receive(Fixtures.wand_of_magic_missiles())
	var result := LongRest.take(member, rogue, _dice([]))
	assert_dict(result.recharged).is_empty()


## La recharge de chaque objet magique du jeu se lit.
func test_every_dawn_recharge_is_a_dice_expression() -> void:
	for file in DirAccess.get_files_at("res://data/magic_items"):
		if not file.ends_with(".tres"):
			continue
		# Seuls les objets à charges en regagnent (pas la potion).
		var item := load("res://data/magic_items/" + file) as MagicItemDef
		if item != null and not item.dawn_recharge.is_empty():
			assert_object(DiceExpression.parse(item.dawn_recharge)).override_failure_message(file).is_not_null()
