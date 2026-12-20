## Montée de niveau (SRD « Level Advancement ») : un personnage change de
## fiche (PartyMember.level_up), par un effet de passage du récit
## (StoryEffect LEVEL_UP) ; les emplacements de sort suivent le niveau
## (SpellcastingFeature.uses_at).
extends "res://tests/helpers/rules_suite.gd"

const LevelTwo := preload("res://tests/helpers/level_two_fixtures.gd")


func test_spell_slots_follow_the_level() -> void:
	var spellcasting := Fixtures.feature(Feature.SPELLCASTING)
	assert_int(spellcasting.uses_at(1)).is_equal(2)
	assert_int(spellcasting.uses_at(2)).is_equal(3)


func test_a_level_two_caster_fights_with_three_slots() -> void:
	var cleric := Combatant.new(LevelTwo.thorgrim_lvl2(), Combatant.Side.PLAYER)
	assert_int(cleric.uses_left(Feature.SPELLCASTING)).is_equal(3)
	assert_int(cleric.hit_dice).is_equal(2)


func test_a_long_rest_gives_back_the_three_slots() -> void:
	var definition := LevelTwo.malevir_lvl2()
	var member := PartyMember.fresh(definition)
	assert_int(member.resources[Feature.SPELLCASTING]).is_equal(3)
	member.resources[Feature.SPELLCASTING] = 0
	LongRest.take(member, definition, _dice([]))
	assert_int(member.resources[Feature.SPELLCASTING]).is_equal(3)


## PV et PV maximum gagnent autant, un dé de vie de plus, un emplacement de
## plus ; ce qui était dépensé le reste.
func test_leveling_up_adds_what_the_new_sheet_gives() -> void:
	var before := Fixtures.thorgrim_lvl1()
	var member := PartyMember.fresh(before)
	member.hp = 4
	member.hit_dice = 0
	member.resources[Feature.SPELLCASTING] = 1
	member.level_up(before, LevelTwo.thorgrim_lvl2())
	assert_str(member.id).is_equal("thorgrim_lvl2")
	assert_int(member.hp).is_equal(11)
	assert_int(member.hit_dice).is_equal(1)
	assert_int(member.resources[Feature.SPELLCASTING]).is_equal(2)


## Une capacité que la nouvelle fiche ajoute arrive avec toutes ses
## utilisations ; les objets trouvés restent.
func test_a_new_feature_comes_with_all_its_uses() -> void:
	var before := Fixtures.alaina_lvl1()
	var after := LevelTwo.alaina_lvl2()
	Fixtures.add_feature(after, Feature.SECOND_WIND)
	var member := PartyMember.fresh(before)
	member.receive(Fixtures.dagger())
	member.level_up(before, after)
	assert_int(member.resources[Feature.SECOND_WIND]).is_equal(2)
	assert_dict(member.extra_items).is_equal({&"dagger": 1})


func test_a_level_up_effect_changes_the_sheet_in_the_story() -> void:
	var run := StoryRun.start(_campaign(), [Fixtures.thorgrim_lvl1(), Fixtures.rollo_lvl1()])
	var before := run.copy()
	run.choose(run.choices()[0], 0, _dice([]))
	assert_str(run.passage_id).is_equal("dawn")
	assert_str(run.definitions[0].id).is_equal("thorgrim_lvl2")
	assert_str(run.party[0].id).is_equal("thorgrim_lvl2")
	assert_int(run.party[0].hp).is_equal(17)
	assert_str(run.definitions[1].id).is_equal("rollo_lvl1")
	# Une copie faite avant garde ses fiches.
	assert_str(before.definitions[0].id).is_equal("thorgrim_lvl1")


## La sauvegarde ne retient que l'id de la fiche : relue, la partie retrouve
## la fiche du niveau 2 par la campagne ; une fiche qu'elle ne donne pas est
## refusée.
func test_a_leveled_up_run_is_read_back() -> void:
	var campaign := _campaign()
	var first: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), Fixtures.rollo_lvl1()]
	var run := StoryRun.start(campaign, first)
	run.choose(run.choices()[0], 0, _dice([]))
	var read := StoryRun.from_dict(run.to_dict(), campaign, first)
	assert_object(read).is_not_null()
	assert_str(read.definitions[0].id).is_equal("thorgrim_lvl2")
	assert_int(read.party[0].resources[Feature.SPELLCASTING]).is_equal(3)
	var forged := run.to_dict()
	var members: Array = forged["party"]
	var rollo: Dictionary = members[1]
	rollo["def_id"] = "rollo_lvl2"
	assert_object(StoryRun.from_dict(forged, campaign, first)).is_null()


func test_story_check_accepts_the_level_up() -> void:
	var first: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), Fixtures.rollo_lvl1()]
	assert_array(StoryCheck.problems(_campaign(), first)).is_empty()


func test_story_check_reports_a_level_up_without_sheet() -> void:
	var campaign := _campaign()
	campaign.passage(&"dawn").effects[0].character = null
	var first: Array[CharacterDef] = [Fixtures.thorgrim_lvl1(), Fixtures.rollo_lvl1()]
	assert_array(StoryCheck.problems(campaign, first)).has_size(1)


## Deux passages : la nuit, puis l'aube où Thorgrim passe au niveau 2.
func _campaign() -> CampaignDef:
	var night := PassageDef.new()
	night.id = &"night"
	var choice := ChoiceDef.new()
	choice.text = "Dormir"
	choice.target = &"dawn"
	night.choices = [choice]
	var dawn := PassageDef.new()
	dawn.id = &"dawn"
	var level_up := StoryEffect.new()
	level_up.kind = StoryEffect.Kind.LEVEL_UP
	level_up.to = &"thorgrim_lvl1"
	level_up.character = LevelTwo.thorgrim_lvl2()
	dawn.effects = [level_up]
	var campaign := CampaignDef.new()
	campaign.id = &"essai"
	campaign.party = [&"thorgrim_lvl1", &"rollo_lvl1"]
	campaign.first_passage = &"night"
	campaign.passages = [night, dawn]
	return campaign
