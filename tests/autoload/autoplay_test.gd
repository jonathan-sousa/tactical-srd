## Mode démo : lecture des arguments et dés à graine.
extends GdUnitTestSuite


func test_off_without_the_flag() -> void:
	var options := Autoplay.parse(PackedStringArray(["--seed=5"]))
	assert_bool(options["enabled"]).is_false()


func test_reads_seed_and_speed() -> void:
	var options := Autoplay.parse(PackedStringArray(["--autoplay", "--seed=42", "--speed=4"]))
	assert_bool(options["enabled"]).is_true()
	assert_int(options["seed"]).is_equal(42)
	assert_float(options["speed"]).is_equal(4.0)


func test_ignores_bad_values_and_bounds_the_speed() -> void:
	var options := Autoplay.parse(PackedStringArray(["--autoplay", "--seed=abc", "--speed=1000"]))
	assert_int(options["seed"]).is_equal(0)
	assert_float(options["speed"]).is_equal(16.0)


func test_reads_the_replay_file() -> void:
	var options := Autoplay.parse(PackedStringArray(["--replay=user://replays/last_combat.json"]))
	assert_str(options["replay"]).is_equal("user://replays/last_combat.json")
	assert_bool(options["enabled"]).is_false()


func test_reads_a_skirmish_encounter_and_party() -> void:
	var options := Autoplay.parse(PackedStringArray(["--encounter=goblin_band", "--party=fighter_lvl1,fighter_lvl1"]))
	assert_str(options["encounter"]).is_equal("goblin_band")
	assert_array(options["party"]).contains_exactly([&"fighter_lvl1", &"fighter_lvl1"])
	assert_bool(options["enabled"]).is_false()


func test_no_skirmish_by_default() -> void:
	var options := Autoplay.parse(PackedStringArray(["--autoplay"]))
	assert_str(options["encounter"]).is_empty()
	assert_array(options["party"]).is_empty()


## La campagne de la démo : nommée par `--campaign`, sinon la première du
## menu (vide).
func test_reads_the_campaign() -> void:
	assert_str(Autoplay.parse(PackedStringArray(["--autoplay"]))["campaign"]).is_empty()
	var options := Autoplay.parse(PackedStringArray(["--autoplay", "--campaign=freeport"]))
	assert_str(options["campaign"]).is_equal("freeport")


func _go(target: StringName, cost: int = 0) -> ChoiceDef:
	var choice := ChoiceDef.new()
	choice.text = str(target)
	choice.target = target
	choice.cost = cost
	return choice


func _passage(id: StringName, choices: Array[ChoiceDef] = []) -> PassageDef:
	var passage := PassageDef.new()
	passage.id = id
	passage.choices = choices
	return passage


## Dans le récit, la démo prend le choix permis qui mène au passage lu le
## moins récemment : jamais lu d'abord, puis le plus ancien.
func test_the_story_choice_goes_where_the_story_has_not_been_lately() -> void:
	var campaign := CampaignDef.new()
	campaign.party = [&"fighter_lvl1"]
	campaign.first_passage = &"hub"
	campaign.passages = [_passage(&"hub", [_go(&"ferry", 15), _go(&"road")]), _passage(&"ferry"), _passage(&"road")]
	var definitions: Array[CharacterDef] = [DataRegistry.default().character(&"fighter_lvl1")]
	var run := StoryRun.start(campaign, definitions)
	assert_str(Autoplay.story_choice(run).target).is_equal("road")
	run.gold = 20
	assert_str(Autoplay.story_choice(run).target).is_equal("ferry")
	run.history.append(&"ferry")
	assert_str(Autoplay.story_choice(run).target).is_equal("road")
	run.history.append(&"road")
	assert_str(Autoplay.story_choice(run).target).is_equal("ferry")
	run.gold = 0
	run.passage().choices.pop_back()
	assert_object(Autoplay.story_choice(run)).is_null()
