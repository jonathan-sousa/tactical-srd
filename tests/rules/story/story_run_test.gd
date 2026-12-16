## Une partie du récit (StoryRun) sur la campagne d'essai de
## tests/fixtures/campaign : une tour, une porte, une grille, un trésor.
extends "res://tests/helpers/rules_suite.gd"

const CAMPAIGN := "res://tests/fixtures/campaign/campaign.tres"
const FIGHTER := 0
const ROGUE := 1

var _campaign: CampaignDef
var _story: StoryRun


func before_test() -> void:
	_campaign = load(CAMPAIGN)
	_story = StoryRun.start(_campaign, _definitions())


func _definitions() -> Array[CharacterDef]:
	var found: Array[CharacterDef] = []
	for id in _campaign.party:
		found.append(DataRegistry.default().character(id))
	return found


func _choice(text: String) -> ChoiceDef:
	for choice in _story.choices():
		if choice.text == text:
			return choice
	return null


func _texts() -> Array[String]:
	var texts: Array[String] = []
	for choice in _story.choices():
		texts.append(choice.text)
	return texts


func test_a_new_run_opens_the_first_passage_with_a_fresh_party() -> void:
	assert_str(_story.passage_id).is_equal("gate")
	assert_array(_story.history).is_equal([&"gate"])
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)
	assert_array(_texts()).is_equal(["Écouter à la porte", "Entrer"])
	assert_int(_story.party[FIGHTER].hp).is_equal(_story.definitions[FIGHTER].max_hp)


func test_a_choice_without_test_leads_to_its_passage() -> void:
	_story.choose(_choice("Entrer"), FIGHTER, _dice([]))
	assert_str(_story.passage_id).is_equal("hall")
	assert_array(_story.history).is_equal([&"gate", &"hall"])


## Réussite : le passage de la réussite, et ses effets (le mot de passe).
## Les choix dont une condition manque sont cachés.
func test_a_passed_test_leads_to_its_success_passage_and_its_effects() -> void:
	_story.choose(_choice("Écouter à la porte"), FIGHTER, _dice([20, 20]))
	assert_str(_story.passage_id).is_equal("overheard")
	assert_array(_story.flags).is_equal([&"knows_password"])
	assert_object(_story.last_check).is_not_null()
	_story.choose(_choice("Entrer"), FIGHTER, _dice([]))
	assert_array(_texts()).is_equal(["Donner le mot de passe", "Crocheter la grille"])


func test_a_failed_test_lets_the_story_go_on() -> void:
	_story.choose(_choice("Écouter à la porte"), FIGHTER, _dice([2, 3]))
	# Le Guerrier peut relancer grâce à l'Inspiration héroïque : il la garde.
	assert_int(_story.status()).is_equal(StoryRun.Status.TESTING)
	_story.answer(false, _dice([]))
	assert_str(_story.passage_id).is_equal("hall")
	assert_array(_texts()).is_equal(["Crocheter la grille", "Rebrousser chemin"])


## Un allié qui maîtrise la compétence aide d'office, sauf si le choix
## impose d'agir seul.
func test_a_proficient_ally_helps_unless_the_choice_says_alone() -> void:
	var listen := _choice("Écouter à la porte")
	assert_int(_story.helper(listen, FIGHTER)).is_equal(ROGUE)
	assert_int(_story.helper(listen, ROGUE)).is_equal(FIGHTER)
	_story.choose(_choice("Entrer"), FIGHTER, _dice([]))
	var lock := _choice("Crocheter la grille")
	assert_int(_story.helper(lock, FIGHTER)).is_equal(-1)
	assert_int(_story.best_roller(lock)).is_equal(ROGUE)
	assert_float(_story.success_chance(lock, ROGUE)).is_greater(_story.success_chance(lock, FIGHTER))


func test_the_questions_of_a_test_come_before_its_passage() -> void:
	_story.choose(_choice("Entrer"), FIGHTER, _dice([]))
	_story.choose(_choice("Crocheter la grille"), ROGUE, _dice([1]))
	assert_int(_story.status()).is_equal(StoryRun.Status.TESTING)
	assert_int(_story.check.question).is_equal(SkillCheck.Question.LUCK)
	assert_array(_story.choices()).is_empty()
	_story.answer(true, _dice([20]))
	assert_str(_story.passage_id).is_equal("vault")


## Le trésor : la baguette donnée au Roublard, un repos court, puis le choix
## qui demande la baguette.
func test_effects_give_an_item_and_a_short_rest() -> void:
	_story.enter(&"vault")
	assert_bool(_story.party[ROGUE].extra_items.has(&"wand_of_magic_missiles")).is_true()
	assert_bool(_story.carries(&"wand_of_magic_missiles")).is_true()
	assert_int(_story.status()).is_equal(StoryRun.Status.RESTING)
	_story.party[FIGHTER].hp = 3
	var results := _story.rest([true, false], _dice([6]))
	assert_int(results[FIGHTER].healed).is_greater(0)
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)
	_story.choose(_choice("Sortir avec la baguette"), FIGHTER, _dice([]))
	assert_int(_story.status()).is_equal(StoryRun.Status.ENDED)


func test_a_won_fight_keeps_the_party_state_and_goes_to_victory() -> void:
	_story.enter(&"guards")
	assert_int(_story.status()).is_equal(StoryRun.Status.FIGHTING)
	var after := PartyMember.from_dict(_story.party[FIGHTER].to_dict())
	after.hp = 4
	_story.finish_combat(true, [after])
	assert_str(_story.passage_id).is_equal("vault")
	assert_int(_story.party[FIGHTER].hp).is_equal(4)


func test_a_lost_fight_goes_to_its_defeat_passage() -> void:
	_story.enter(&"guards")
	_story.finish_combat(false)
	assert_str(_story.passage_id).is_equal("captured")
	assert_int(_story.status()).is_equal(StoryRun.Status.ENDED)


## Sans passage de défaite : l'écran de défaite.
func test_a_lost_fight_without_defeat_passage_ends_the_run() -> void:
	var guards := _campaign.passage(&"guards").duplicate() as PassageDef
	guards.defeat_passage = &""
	var campaign := _campaign.duplicate() as CampaignDef
	var passages: Array[PassageDef] = []
	for passage in _campaign.passages:
		passages.append(guards if passage.id == &"guards" else passage)
	campaign.passages = passages
	_story = StoryRun.start(campaign, _definitions())
	_story.enter(&"guards")
	_story.finish_combat(false)
	assert_int(_story.status()).is_equal(StoryRun.Status.DEFEATED)


func test_a_run_is_written_and_read_back() -> void:
	_story.choose(_choice("Écouter à la porte"), FIGHTER, _dice([20, 20]))
	_story.party[ROGUE].hp = 5
	var read := StoryRun.from_dict(JSON.parse_string(JSON.stringify(_story.to_dict())), _campaign, _definitions())
	assert_object(read).is_not_null()
	assert_str(read.passage_id).is_equal("overheard")
	assert_array(read.flags).is_equal([&"knows_password"])
	assert_array(read.history).is_equal([&"gate", &"overheard"])
	assert_int(read.party[ROGUE].hp).is_equal(5)
	assert_bool(read.rest_pending).is_false()


func test_a_run_that_does_not_fit_the_campaign_is_refused() -> void:
	var written := _story.to_dict()
	var cases: Array[Dictionary] = []
	for change: Array in [
		["passage", "nowhere"],
		["passage", 3],
		["flags", "knows_password"],
		["flags", [3]],
		["history", null],
		["rest_pending", "oui"],
		["party", []],
		["party", [written["party"][1], written["party"][0]]],
	]:
		var broken := written.duplicate(true)
		broken[change[0]] = change[1]
		cases.append(broken)
	for broken in cases:
		(
			assert_object(StoryRun.from_dict(broken, _campaign, _definitions()))
			. override_failure_message(str(broken))
			. is_null()
		)
