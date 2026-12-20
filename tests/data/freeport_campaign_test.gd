## La campagne de Freeport (docs/freeport-decoupage.md), partie I : l'arrivée
## sur les quais, la presse, la défaite qui mène à la cale, l'offre d'Egil.
extends GdUnitTestSuite

var _registry: DataRegistry
var _campaign: CampaignDef


func before() -> void:
	_registry = DataRegistry.load_from()
	_campaign = _registry.campaign(&"freeport")


func test_the_four_pregenerated_characters_play_it() -> void:
	assert_array(_campaign.party).contains_exactly([&"thorgrim_lvl1", &"rollo_lvl1", &"alaina_lvl1", &"malevir_lvl1"])
	assert_str(_campaign.first_passage).is_equal("docks")
	assert_str(_campaign.defeat_message).is_not_empty()


## Scène 1 : Perception DD 15 pour remarquer le jeune homme en robe ; la
## presse se combat de toute façon.
func test_the_docks_offer_a_perception_test_before_the_press_gang() -> void:
	var look := _campaign.passage(&"docks").choices[0]
	assert_str(look.skill).is_equal(CharacterDef.PERCEPTION)
	assert_int(look.dc).is_equal(15)
	assert_str(look.success_passage).is_equal("stranger_seen")
	assert_str(look.failure_passage).is_equal("press_gang")
	assert_str(_campaign.passage(&"docks").choices[1].target).is_equal("press_gang")
	var seen := _campaign.passage(&"stranger_seen").effects
	assert_int(seen.size()).is_equal(1)
	assert_int(seen[0].kind).is_equal(StoryEffect.Kind.SET_FLAG)
	assert_str(seen[0].flag).is_equal("stranger_seen")


## Scène 2 : la presse, qui assomme ; gagnée, Egil approche ; perdue, le
## groupe se réveille dans la cale (décision 4 du 2026-12-07). Les deux
## chemins mènent à l'offre d'Egil.
func test_the_press_gang_leads_to_egil_win_or_lose() -> void:
	for id: StringName in [&"stranger_seen", &"press_gang"]:
		var passage := _campaign.passage(id)
		assert_object(passage.encounter).is_same(_registry.encounter(&"press_gang"))
		assert_bool(passage.encounter.lethal).is_false()
		assert_str(passage.victory_passage).is_equal("press_routed")
		assert_str(passage.defeat_passage).is_equal("ship_hold")
	for id: StringName in [&"press_routed", &"ship_hold"]:
		assert_str(_campaign.passage(id).choices[0].target).override_failure_message(id).is_equal("egil_offer")
	assert_bool(_campaign.passage(&"egil_offer").is_end()).is_true()


## Débarqués sans le sou : la bourse commence vide, et rien ne la remplit
## avant l'offre d'Egil.
func test_the_party_arrives_penniless() -> void:
	var definitions: Array[CharacterDef] = []
	for id in _campaign.party:
		definitions.append(_registry.character(id))
	assert_int(StoryRun.start(_campaign, definitions).gold).is_equal(0)
	for passage in _campaign.passages:
		for effect in passage.effects:
			assert_int(effect.kind).is_not_equal(StoryEffect.Kind.GAIN_GOLD)
