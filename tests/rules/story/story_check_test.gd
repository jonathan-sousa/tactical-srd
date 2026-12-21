## Garde-fou des campagnes (StoryCheck) et parties automatiques : la
## campagne d'essai se termine toujours ; une campagne cassée exprès est
## signalée.
extends "res://tests/helpers/rules_suite.gd"

const CAMPAIGN := "res://tests/fixtures/campaign/campaign.tres"
## Graines des parties automatiques, et nombre de gestes au plus par partie.
const SEEDS := 30
const MAX_STEPS := 100


func _definitions(campaign: CampaignDef) -> Array[CharacterDef]:
	var found: Array[CharacterDef] = []
	for id in campaign.party:
		found.append(DataRegistry.default().character(id))
	return found


func _passage(id: StringName, choices: Array[ChoiceDef]) -> PassageDef:
	var passage := PassageDef.new()
	passage.id = id
	passage.choices = choices
	return passage


func _go(target: StringName, conditions: Array[StoryCondition] = []) -> ChoiceDef:
	var choice := ChoiceDef.new()
	choice.text = str(target)
	choice.target = target
	choice.conditions = conditions
	return choice


func _campaign_of(passages: Array[PassageDef]) -> CampaignDef:
	var campaign := CampaignDef.new()
	campaign.party = [&"fighter_lvl1", &"rogue_lvl1"]
	campaign.first_passage = passages[0].id
	campaign.passages = passages
	return campaign


func _problems(passages: Array[PassageDef]) -> Array[String]:
	var campaign := _campaign_of(passages)
	return StoryCheck.problems(campaign, _definitions(campaign))


func test_the_test_campaign_always_ends() -> void:
	var campaign: CampaignDef = load(CAMPAIGN)
	assert_array(StoryCheck.problems(campaign, _definitions(campaign))).is_empty()


func test_a_missing_passage_is_reported() -> void:
	var problems := _problems([_passage(&"start", [_go(&"nowhere")])])
	assert_str(problems[0]).contains("nowhere")


## Un choix caché pour toujours : rien à faire au passage « start ».
func test_a_passage_without_any_offered_choice_is_reported() -> void:
	var flag := StoryCondition.new()
	flag.flag = &"never_set"
	var problems := _problems([_passage(&"start", [_go(&"end", [flag])]), _passage(&"end", [])])
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("Aucun choix"))).is_true()


## Un choix trop cher pour la bourse ne mène nulle part ; avec les pièces
## trouvées en route, il devient possible.
func test_a_choice_too_dear_for_the_purse_is_no_way_out() -> void:
	var toll := _go(&"end")
	toll.cost = 5
	var problems := _problems([_passage(&"start", [toll]), _passage(&"end", [])])
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("Aucun choix"))).is_true()
	var coins := StoryEffect.new()
	coins.kind = StoryEffect.Kind.GAIN_GOLD
	coins.gold = 5
	var start := _passage(&"start", [toll])
	start.effects = [coins]
	assert_array(_problems([start, _passage(&"end", [])])).is_empty()


func _rockfall(damage: String, to: StringName = &"") -> StoryEffect:
	var effect := StoryEffect.new()
	effect.kind = StoryEffect.Kind.SAVING_THROW
	effect.damage = damage
	effect.to = to
	return effect


## Un danger qui fait des dégâts peut faire tomber tout le groupe : la
## défaite est une fin, la campagne se termine toujours.
func test_a_harmful_hazard_may_end_the_game() -> void:
	var slope := _passage(&"start", [_go(&"end")])
	slope.effects = [_rockfall("1d6")]
	assert_array(_problems([slope, _passage(&"end", [])])).is_empty()


func test_a_hazard_with_unreadable_damage_or_a_stranger_is_reported() -> void:
	var slope := _passage(&"start", [_go(&"end")])
	slope.effects = [_rockfall("beaucoup"), _rockfall("1d6", &"inconnu")]
	var problems := _problems([slope, _passage(&"end", [])])
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("beaucoup"))).is_true()
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("inconnu"))).is_true()


## Une aide de jeu donnée doit être listée par la campagne : son écran la
## retrouve par là, et la sauvegarde aussi.
func test_a_handout_outside_the_campaign_is_reported() -> void:
	var given := StoryEffect.new()
	given.kind = StoryEffect.Kind.GIVE_HANDOUT
	given.handout = HandoutDef.new()
	given.handout.id = &"letter"
	var start := _passage(&"start", [])
	start.effects = [given]
	assert_array(_problems([start])).contains(["Aide de jeu hors de la campagne au passage start."])
	var campaign := _campaign_of([start])
	campaign.handouts = [given.handout]
	assert_array(StoryCheck.problems(campaign, _definitions(campaign))).is_empty()


## Quinze pièces à visiter dans n'importe quel ordre, qui lèvent chacune
## un drapeau qu'aucun choix ne lit : 2^15 combinaisons de drapeaux, mais une
## seule situation par passage, puisque ces drapeaux ne changent rien à la
## suite.
func test_flags_no_choice_reads_do_not_multiply_situations() -> void:
	var hub_choices: Array[ChoiceDef] = [_go(&"end")]
	var passages: Array[PassageDef] = []
	for i in 15:
		var room := _passage(StringName("room_%d" % i), [_go(&"hub")])
		var visited := StoryEffect.new()
		visited.flag = StringName("visited_%d" % i)
		room.effects = [visited]
		passages.append(room)
		hub_choices.append(_go(room.id))
	passages.push_front(_passage(&"hub", hub_choices))
	passages.append(_passage(&"end", []))
	assert_array(_problems(passages)).is_empty()


## Quinze lieux en file, chacun avec son action facultative, qu'un choix
## lit sur place : 2^15 combinaisons de drapeaux à la fin, mais un drapeau
## qu'aucun passage atteignable ne lira plus ne distingue plus deux
## situations.
func test_flags_left_behind_do_not_multiply_situations() -> void:
	var passages: Array[PassageDef] = []
	for i in 15:
		var next := StringName("place_%d" % (i + 1)) if i < 14 else &"end"
		var untouched := StoryCondition.new()
		untouched.kind = StoryCondition.Kind.FLAG_CLEAR
		untouched.flag = StringName("searched_%d" % i)
		passages.append(
			_passage(StringName("place_%d" % i), [_go(StringName("search_%d" % i), [untouched]), _go(next)])
		)
		var search := _passage(StringName("search_%d" % i), [_go(next)])
		var searched := StoryEffect.new()
		searched.flag = untouched.flag
		search.effects = [searched]
		passages.append(search)
	passages.append(_passage(&"end", []))
	assert_array(_problems(passages)).is_empty()


func test_a_loop_without_exit_is_reported() -> void:
	var problems := _problems([_passage(&"a", [_go(&"b")]), _passage(&"b", [_go(&"a")])])
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("Aucune fin"))).is_true()


func test_an_unreachable_passage_is_reported() -> void:
	var problems := _problems([_passage(&"start", []), _passage(&"lost", [])])
	assert_array(problems).contains(["Passage jamais atteint : lost."])


func test_a_test_without_failure_passage_is_reported() -> void:
	var choice := ChoiceDef.new()
	choice.skill = CharacterDef.STEALTH
	choice.success_passage = &"end"
	var problems := _problems([_passage(&"start", [choice]), _passage(&"end", [])])
	assert_bool(problems.any(func(problem: String) -> bool: return problem.contains("suite"))).is_true()


func test_an_unknown_skill_is_reported() -> void:
	var choice := ChoiceDef.new()
	choice.skill = &"juggling"
	choice.success_passage = &"end"
	choice.failure_passage = &"end"
	var problems := _problems([_passage(&"start", [choice]), _passage(&"end", [])])
	assert_str(problems[0]).contains("juggling")


## Parties automatiques : le premier choix proposé, le meilleur personnage,
## toujours relancer, tout le monde dépense son dé de vie, un combat gagné
## ou perdu au hasard. Chacune se termine.
func test_automatic_runs_end() -> void:
	var campaign: CampaignDef = load(CAMPAIGN)
	var endings := {}
	for seed_value in SEEDS:
		var dice := Dice.seeded(seed_value)
		var run := StoryRun.start(campaign, _definitions(campaign))
		var steps := 0
		while run.status() not in [StoryRun.Status.ENDED, StoryRun.Status.DEFEATED] and steps < MAX_STEPS:
			_play(run, dice)
			steps += 1
		assert_int(steps).override_failure_message("graine %d" % seed_value).is_less(MAX_STEPS)
		endings[run.passage_id] = true
	# Les dés mènent à plus d'une fin.
	assert_int(endings.size()).is_greater(1)


func _play(run: StoryRun, dice: Dice) -> void:
	match run.status():
		StoryRun.Status.CHOOSING:
			var choice := run.choices()[0]
			run.choose(choice, run.best_roller(choice), dice)
		StoryRun.Status.TESTING:
			run.answer(run.check.automatic_answer(), dice)
		StoryRun.Status.RESTING:
			run.rest([true, true], dice)
		StoryRun.Status.FIGHTING:
			run.finish_combat(dice.roll_die(2) == 1)
