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
	assert_int(_story.check.question).is_equal(StoryTest.Question.LUCK)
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


# --- Repos long et bourse --------------------------------------------------------


func _effect(kind: StoryEffect.Kind, gold: int = 0) -> StoryEffect:
	var effect := StoryEffect.new()
	effect.kind = kind
	effect.gold = gold
	return effect


func _go(text: String, target: StringName, cost: int = 0) -> ChoiceDef:
	var choice := ChoiceDef.new()
	choice.text = text
	choice.target = target
	choice.cost = cost
	return choice


## Un camp (repos long, 10 po trouvées) ; le passeur coûte 15 po, la route
## est gratuite mais un péage y prend 25 po (moins si la bourse est plus
## légère).
func _camp_run() -> StoryRun:
	var camp := PassageDef.new()
	camp.id = &"camp"
	camp.effects = [_effect(StoryEffect.Kind.LONG_REST), _effect(StoryEffect.Kind.GAIN_GOLD, 10)]
	camp.choices = [_go("Payer le passeur", &"ferry", 15), _go("Marcher", &"road")]
	var road := PassageDef.new()
	road.id = &"road"
	road.effects = [_effect(StoryEffect.Kind.PAY_GOLD, 25)]
	var ferry := PassageDef.new()
	ferry.id = &"ferry"
	var campaign := CampaignDef.new()
	campaign.party = _campaign.party
	campaign.first_passage = &"camp"
	campaign.passages = [camp, road, ferry]
	return StoryRun.start(campaign, _definitions())


func test_a_long_rest_effect_waits_for_its_dice() -> void:
	_story = _camp_run()
	assert_int(_story.status()).is_equal(StoryRun.Status.RESTING)
	_story.party[FIGHTER].hp = 2
	var results := _story.long_rest(_dice([]))
	assert_int(results[FIGHTER].healed).is_equal(_story.definitions[FIGHTER].max_hp - 2)
	assert_int(_story.party[FIGHTER].hp).is_equal(_story.definitions[FIGHTER].max_hp)
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)


## Un choix trop cher reste proposé, mais ne se joue pas ; un choix payé
## vide la bourse d'autant.
func test_a_choice_costs_gold() -> void:
	_story = _camp_run()
	_story.long_rest(_dice([]))
	assert_int(_story.gold).is_equal(10)
	assert_array(_texts()).is_equal(["Payer le passeur", "Marcher"])
	assert_bool(_story.can_afford(_choice("Payer le passeur"))).is_false()
	assert_bool(_story.can_afford(_choice("Marcher"))).is_true()
	_story.gold = 20
	_story.choose(_choice("Payer le passeur"), FIGHTER, _dice([]))
	assert_str(_story.passage_id).is_equal("ferry")
	assert_int(_story.gold).is_equal(5)


## On ne paie jamais plus que la bourse ne contient.
func test_paying_stops_at_an_empty_purse() -> void:
	_story = _camp_run()
	_story.long_rest(_dice([]))
	_story.choose(_choice("Marcher"), FIGHTER, _dice([]))
	assert_int(_story.gold).is_equal(0)


func test_the_purse_and_the_long_rest_are_written_and_read_back() -> void:
	_story = _camp_run()
	var campaign := _story.campaign
	var read := StoryRun.from_dict(JSON.parse_string(JSON.stringify(_story.to_dict())), campaign, _definitions())
	assert_int(read.gold).is_equal(10)
	assert_bool(read.long_rest_pending).is_true()
	for change: Array in [["gold", -1], ["gold", 1.5], ["gold", "10"], ["long_rest_pending", null]]:
		var broken := _story.to_dict()
		broken[change[0]] = change[1]
		(
			assert_object(StoryRun.from_dict(broken, campaign, _definitions()))
			. override_failure_message(str(change))
			. is_null()
		)


# --- Dangers -------------------------------------------------------------------


## Un éboulement : sauvegarde de Dextérité DD 12, 1d6 contondants pour ceux
## qui ratent ; `to` vide, tout le groupe y est exposé.
func _hazard_run(to: StringName = &"") -> StoryRun:
	var rockfall := _effect(StoryEffect.Kind.SAVING_THROW)
	rockfall.ability = Abilities.Ability.DEXTERITY
	rockfall.dc = 12
	rockfall.damage = "1d6"
	rockfall.to = to
	var slope := PassageDef.new()
	slope.id = &"slope"
	slope.effects = [rockfall]
	slope.choices = [_go("Continuer", &"top")]
	var top := PassageDef.new()
	top.id = &"top"
	var campaign := CampaignDef.new()
	campaign.party = _campaign.party
	campaign.first_passage = &"slope"
	campaign.passages = [slope, top]
	return StoryRun.start(campaign, _definitions())


## Le Guerrier rate (5 + 1), la Roublarde réussit (9 + 5) : les dégâts (4)
## ne tombent que sur le Guerrier, lancés une fois.
func test_a_hazard_asks_each_exposed_member_for_a_saving_throw() -> void:
	_story = _hazard_run()
	_story.party[FIGHTER].resources[Feature.HEROIC_INSPIRATION] = 0
	assert_int(_story.status()).is_equal(StoryRun.Status.SAVING)
	_story.save(_dice([5]))
	assert_int(_story.status()).is_equal(StoryRun.Status.SAVING)
	_story.save(_dice([9, 4]))
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)
	var result := _story.last_hazard
	assert_int(result.saves.size()).is_equal(2)
	assert_int(result.damage).is_equal(4)
	assert_int(_story.party[FIGHTER].hp).is_equal(_story.definitions[FIGHTER].max_hp - 4)
	assert_int(_story.party[ROGUE].hp).is_equal(_story.definitions[ROGUE].max_hp)


## Un jet raté peut attendre une réponse (Inspiration) avant le suivant.
func test_a_hazard_saving_throw_can_wait_for_an_answer() -> void:
	_story = _hazard_run()
	_story.save(_dice([5]))
	assert_int(_story.status()).is_equal(StoryRun.Status.TESTING)
	_story.answer(true, _dice([15]))
	assert_int(_story.status()).is_equal(StoryRun.Status.SAVING)


func test_nobody_failed_no_damage_rolled() -> void:
	_story = _hazard_run()
	_story.save(_dice([12]))
	_story.save(_dice([12]))
	assert_int(_story.last_hazard.damage).is_equal(0)
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)


func test_a_hazard_can_name_its_only_target() -> void:
	_story = _hazard_run(&"rogue_lvl1")
	assert_array(_story.exposed(_story.hazards[0])).is_equal([ROGUE])
	_story.save(_dice([2, 6]))
	assert_int(_story.party[ROGUE].hp).is_equal(_story.definitions[ROGUE].max_hp - 6)
	assert_int(_story.party[FIGHTER].hp).is_equal(_story.definitions[FIGHTER].max_hp)


## Hors combat, à 0 PV, on est stabilisé et relevé à 1 PV.
func test_a_member_brought_to_zero_is_stabilized_at_one_hit_point() -> void:
	_story = _hazard_run(&"rogue_lvl1")
	_story.party[ROGUE].hp = 3
	_story.save(_dice([2, 6]))
	assert_int(_story.party[ROGUE].hp).is_equal(1)
	assert_array(_story.last_hazard.fallen).is_equal([&"rogue_lvl1"])
	assert_int(_story.status()).is_equal(StoryRun.Status.CHOOSING)


## Tout le groupe tombe : la partie est perdue, et l'écran de défaite
## proposera de reprendre au dernier choix.
func test_the_whole_party_brought_to_zero_loses_the_game() -> void:
	_story = _hazard_run()
	_story.party[FIGHTER].hp = 2
	_story.party[FIGHTER].resources[Feature.HEROIC_INSPIRATION] = 0
	_story.party[ROGUE].hp = 2
	_story.save(_dice([3]))
	_story.save(_dice([2, 5]))
	assert_int(_story.status()).is_equal(StoryRun.Status.DEFEATED)
	assert_int(_story.defeat).is_equal(StoryRun.Defeat.HAZARD)


# --- Aides de jeu ----------------------------------------------------------------


## Une lettre trouvée au camp ; revenir au camp ne la donne pas deux fois.
func _letter_run() -> StoryRun:
	var letter := HandoutDef.new()
	letter.id = &"letter"
	letter.title = "Lettre"
	var given := _effect(StoryEffect.Kind.GIVE_HANDOUT)
	given.handout = letter
	var camp := PassageDef.new()
	camp.id = &"camp"
	camp.effects = [given]
	camp.choices = [_go("Revenir", &"camp")]
	var campaign := CampaignDef.new()
	campaign.party = _campaign.party
	campaign.first_passage = &"camp"
	campaign.passages = [camp]
	campaign.handouts = [letter]
	return StoryRun.start(campaign, _definitions())


func test_a_handout_is_found_once() -> void:
	_story = _letter_run()
	assert_array(_story.handouts).is_equal([&"letter"])
	_story.choose(_choice("Revenir"), FIGHTER, _dice([]))
	assert_array(_story.handouts).is_equal([&"letter"])
	assert_str(_story.campaign.handouts_of(_story.handouts)[0].title).is_equal("Lettre")
	assert_array(_story.copy().handouts).is_equal([&"letter"])


func test_handouts_are_written_and_read_back() -> void:
	_story = _letter_run()
	var campaign := _story.campaign
	var read := StoryRun.from_dict(JSON.parse_string(JSON.stringify(_story.to_dict())), campaign, _definitions())
	assert_array(read.handouts).is_equal([&"letter"])
	for change: Variant in [null, "letter", [3], ["inconnue"]]:
		var broken := _story.to_dict()
		broken["handouts"] = change
		(
			assert_object(StoryRun.from_dict(broken, campaign, _definitions()))
			. override_failure_message(str(change))
			. is_null()
		)
