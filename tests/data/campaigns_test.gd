## Garde-fou des campagnes : chaque dossier de `res://data/campaigns/` est
## une campagne complète (campaign.tres et ses passages, un par fichier),
## qui se termine toujours (StoryCheck). Puis l'histoire des gobelins.
extends GdUnitTestSuite

const CAMPAIGNS := "res://data/campaigns"

var _registry: DataRegistry


func before() -> void:
	_registry = DataRegistry.load_from()


func test_every_campaign_folder_holds_a_campaign_that_always_ends() -> void:
	var folders := DirAccess.get_directories_at(CAMPAIGNS)
	assert_array(Array(folders)).is_not_empty()
	for folder in folders:
		var path := CAMPAIGNS.path_join(folder).path_join("campaign.tres")
		var campaign := ResourceLoader.load(path) as CampaignDef
		assert_object(campaign).override_failure_message("%s n'est pas un CampaignDef" % path).is_not_null()
		if campaign == null:
			continue
		assert_str(campaign.id).is_equal(folder)
		var problems := StoryCheck.problems(campaign, _definitions(campaign))
		assert_array(problems).override_failure_message("%s : %s" % [folder, "\n".join(problems)]).is_empty()


## Chaque passage est un fichier du dossier `passages/` de sa campagne,
## nommé d'après son id, et chaque fichier de ce dossier est un passage de
## la campagne : rien n'est oublié, rien n'est emprunté à une autre.
func test_each_passage_is_a_file_of_its_campaign_folder() -> void:
	for folder in DirAccess.get_directories_at(CAMPAIGNS):
		var passages_folder := CAMPAIGNS.path_join(folder).path_join("passages")
		var campaign := ResourceLoader.load(CAMPAIGNS.path_join(folder).path_join("campaign.tres")) as CampaignDef
		var files: Array[String] = []
		for file in ResourceLoader.list_directory(passages_folder):
			files.append(file)
		var ids: Array[String] = []
		for passage in campaign.passages:
			assert_str(passage.resource_path).is_equal(passages_folder.path_join("%s.tres" % passage.id))
			ids.append("%s.tres" % passage.id)
		assert_array(files).contains_exactly_in_any_order(ids)


## De même, chaque aide de jeu est un fichier du dossier `handouts/` de sa
## campagne, nommé d'après son id.
func test_each_handout_is_a_file_of_its_campaign_folder() -> void:
	for folder in DirAccess.get_directories_at(CAMPAIGNS):
		var handouts_folder := CAMPAIGNS.path_join(folder).path_join("handouts")
		var campaign := ResourceLoader.load(CAMPAIGNS.path_join(folder).path_join("campaign.tres")) as CampaignDef
		var files: Array[String] = []
		for file in ResourceLoader.list_directory(handouts_folder):
			files.append(file)
		var ids: Array[String] = []
		for handout in campaign.handouts:
			assert_str(handout.resource_path).is_equal(handouts_folder.path_join("%s.tres" % handout.id))
			assert_str(handout.title).is_not_empty()
			assert_str(handout.text).is_not_empty()
			ids.append("%s.tres" % handout.id)
		assert_array(files).contains_exactly_in_any_order(ids)


func test_the_registry_plays_the_goblin_campaign() -> void:
	assert_str(_registry.campaign.id).is_equal("goblins")
	assert_array(_registry.campaign.party).contains_exactly([&"fighter_lvl1", &"rogue_lvl1"])
	assert_str(_registry.campaign.defeat_message).is_not_empty()


## Les ids de la 1.9.0 restent ceux des passages : une sauvegarde v6 reprend
## au même endroit (SaveManager._migrate_v6_to_v7).
func test_the_story_steps_of_1_9_are_still_passages() -> void:
	for id: StringName in [&"intro", &"after_ambush", &"goblin_band", &"victory"]:
		assert_object(_registry.campaign.passage(id)).override_failure_message(id).is_not_null()


## L'embuscade suit l'introduction ; la bande se combat quelle que soit
## l'approche ; un repos court entre les deux combats, et seulement là.
func test_the_two_fights_and_the_rest_between_them() -> void:
	var campaign := _registry.campaign
	assert_object(campaign.passage(&"intro").encounter).is_same(_registry.encounter(&"goblin_ambush"))
	assert_str(campaign.passage(&"intro").victory_passage).is_equal("after_ambush")
	for id: StringName in [&"goblin_band", &"ridge_unseen", &"ridge_seen"]:
		assert_object(campaign.passage(id).encounter).is_same(_registry.encounter(&"goblin_band"))
		assert_str(campaign.passage(id).victory_passage).is_equal("victory")
	for passage in campaign.passages:
		var rests := passage.effects.any(
			func(effect: StoryEffect) -> bool: return effect.kind == StoryEffect.Kind.SHORT_REST
		)
		assert_bool(rests).override_failure_message("Repos court : %s" % passage.id).is_equal(
			passage.id == &"after_ambush"
		)


## La baguette se mérite : seule une fouille réussie la donne, au Roublard,
## avec le registre de la caravane qui dit à qui elle était destinée.
func test_the_wand_is_found_only_by_a_successful_search() -> void:
	var campaign := _registry.campaign
	var search := campaign.passage(&"after_ambush").choices[0]
	assert_str(search.skill).is_equal(CharacterDef.PERCEPTION)
	assert_int(search.dc).is_equal(10)
	assert_str(search.success_passage).is_equal("wand_found")
	assert_str(search.failure_passage).is_equal("nothing_found")
	for passage in campaign.passages:
		for effect in passage.effects:
			if effect.kind == StoryEffect.Kind.GIVE_ITEM:
				assert_str(passage.id).is_equal("wand_found")
				assert_object(effect.item).is_same(_registry.item(&"wand_of_magic_missiles"))
				assert_str(effect.to).is_equal("rogue_lvl1")
			if effect.kind == StoryEffect.Kind.GIVE_HANDOUT:
				assert_str(passage.id).is_equal("wand_found")
				assert_object(effect.handout).is_same(campaign.handout(&"caravan_ledger"))


func test_no_line_is_empty() -> void:
	for passage in _registry.campaign.passages:
		if passage.encounter == null or passage.id == &"intro":
			assert_array(passage.lines).override_failure_message(passage.id).is_not_empty()
		for line in passage.lines:
			assert_str(line.speaker.strip_edges()).is_not_empty()
			assert_str(line.text.strip_edges()).is_not_empty()


func _definitions(campaign: CampaignDef) -> Array[CharacterDef]:
	var definitions: Array[CharacterDef] = []
	for id in campaign.party:
		definitions.append(_registry.character(id))
	return definitions
