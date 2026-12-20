## La campagne de Freeport (docs/freeport-decoupage.md), partie I : l'arrivée
## sur les quais, la presse, la défaite qui mène à la cale, l'offre d'Egil,
## ses réponses et la Plume du Lettré.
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


## Scène 3 : débarqués sans le sou, le groupe ne reçoit d'or que d'Egil, dix
## pièces chacun quand il accepte. Refuser ne fait que remettre l'offre au
## lendemain.
func test_egil_pays_ten_gold_each_on_acceptance() -> void:
	assert_int(_start().gold).is_equal(0)
	for passage in _campaign.passages:
		for effect in passage.effects:
			if effect.kind == StoryEffect.Kind.GAIN_GOLD:
				assert_str(passage.id).is_equal("offer_accepted")
				assert_int(effect.gold).is_equal(40)
	var declined := _campaign.passage(&"offer_declined").choices
	assert_int(declined.size()).is_equal(1)
	assert_str(declined[0].target).is_equal("offer_accepted")


## Cinq questions, une réponse chacune, puis elles disparaissent ; Intuition
## (DD 10) dit qu'Egil est sincère. Une fois engagé, on suit Egil à l'auberge.
func test_each_question_to_egil_is_asked_once() -> void:
	var run := _start()
	run.enter(&"egil_questions")
	assert_int(_questions(run).size()).is_equal(5)
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	assert_str(run.passage_id).is_equal("egil_questions")
	assert_int(_questions(run).size()).is_equal(4)
	var judge: ChoiceDef = run.choices().filter(func(choice: ChoiceDef) -> bool: return not choice.skill.is_empty())[0]
	assert_str(judge.skill).is_equal(CharacterDef.INSIGHT)
	assert_int(judge.dc).is_equal(10)
	assert_bool(_texts(run).has("Suivre Egil jusqu'à la Plume du Lettré")).is_false()
	run.flags.append(&"hired")
	assert_bool(_texts(run).has("Suivre Egil jusqu'à la Plume du Lettré")).is_true()
	assert_bool(_texts(run).has("Accepter l'offre")).is_false()


## Scène 4 et 5 : à l'auberge, une tournée (1 po) pour les rumeurs, une fois
## (Persuasion DD 10) ; une chambre (1 po) pour un repos long.
func test_the_inn_sells_rumors_and_a_long_rest() -> void:
	var choices := _campaign.passage(&"inn").choices
	assert_str(choices[0].skill).is_equal(CharacterDef.PERSUASION)
	assert_int(choices[0].dc).is_equal(10)
	assert_int(choices[0].cost).is_equal(1)
	assert_int(choices[1].cost).is_equal(1)
	assert_str(choices[1].target).is_equal("inn_night")
	var rest := _campaign.passage(&"inn_night").effects
	assert_bool(rest.any(func(effect: StoryEffect) -> bool: return effect.kind == StoryEffect.Kind.LONG_REST)).is_true()
	assert_int(_campaign.passage(&"rumors_heard").lines.size()).is_equal(6)
	assert_bool(_campaign.passage(&"investigation").is_end()).is_true()


func _start() -> StoryRun:
	var definitions: Array[CharacterDef] = []
	for id in _campaign.party:
		definitions.append(_registry.character(id))
	return StoryRun.start(_campaign, definitions)


func _texts(run: StoryRun) -> Array[String]:
	var texts: Array[String] = []
	for choice in run.choices():
		texts.append(choice.text)
	return texts


func _questions(run: StoryRun) -> Array[String]:
	return _texts(run).filter(func(text: String) -> bool: return text.ends_with("?"))
