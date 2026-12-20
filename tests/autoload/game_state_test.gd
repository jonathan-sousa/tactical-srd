## Progression dans le récit. On teste une instance neuve de GameState, sans
## toucher au singleton du jeu ni changer de scène.
extends GdUnitTestSuite

const GameStateScript := preload("res://autoload/game_state.gd")
const FixedDice := preload("res://tests/helpers/fixed_dice.gd")

var _game: GameStateScript


func before_test() -> void:
	# Note gdUnit4 : auto_free() libère le Node à la fin du test.
	_game = auto_free(GameStateScript.new())
	_game.setup(DataRegistry.load_from())
	# Aucun dé : chaque test qui en lance donne les siens.
	_game.story_dice = FixedDice.new([] as Array[int])


## Le Guerrier à la fin d'un combat gagné.
func _survivor(hp: int, second_wind_uses: int = 2, inspiration: bool = true) -> Combatant:
	var fighter := Combatant.new(_game.party_definitions()[0], Combatant.Side.PLAYER)
	fighter.hp = hp
	fighter.resources[Feature.SECOND_WIND] = second_wind_uses
	fighter.resources[Feature.HEROIC_INSPIRATION] = 1 if inspiration else 0
	return fighter


func _survivors(fighter: Combatant) -> Array[Combatant]:
	return [fighter]


func _choice(text: String) -> ChoiceDef:
	for choice in _game.run.choices():
		if choice.text == text:
			return choice
	return null


## Nouvelle partie, embuscade gagnée, repos pris sans dé de vie : le groupe
## devant les caisses.
func _after_the_ambush() -> void:
	_game.new_game()
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(_survivor(12)))
	_game.take_short_rest([false, false] as Array[bool])


func test_new_game_starts_at_the_first_passage_with_full_hp() -> void:
	_game.new_game()
	assert_str(_game.run.passage_id).is_equal("intro")
	assert_object(_game.passage()).is_same(_game.campaign.passage(&"intro"))
	assert_int(_game.party.size()).is_equal(2)
	assert_str(_game.party[1].id).is_equal(&"rogue_lvl1")
	assert_int(_game.party[1].hp).is_equal(10)
	assert_int(_game.party[0].hp).is_equal(12)
	assert_int(_game.party[0].uses_left(Feature.SECOND_WIND)).is_equal(2)
	assert_bool(_game.party[0].uses_left(Feature.HEROIC_INSPIRATION) > 0).is_true()
	assert_bool(_game.story_completed).is_false()
	assert_bool(_game.has_game()).is_true()
	# L'introduction finit sur l'embuscade.
	assert_int(_game.run.status()).is_equal(StoryRun.Status.FIGHTING)


func test_the_party_is_the_one_named_by_the_campaign() -> void:
	var ids: Array[StringName] = []
	for definition in _game.party_definitions():
		ids.append(definition.id)
	assert_array(ids).contains_exactly(_game.campaign.party)


## Avant toute partie, la campagne jouée est la première du menu ; une
## nouvelle partie peut en choisir une autre, avec son groupe.
func test_new_game_plays_the_chosen_campaign() -> void:
	assert_str(_game.campaign.id).is_equal("goblins")
	_game.new_game(_game.registry.campaign(&"freeport"))
	assert_str(_game.campaign.id).is_equal("freeport")
	assert_str(_game.run.passage_id).is_equal("docks")
	assert_int(_game.party.size()).is_equal(4)
	assert_str(_game.party[0].id).is_equal(&"thorgrim_lvl1")
	# Sans campagne nommée, la nouvelle partie garde celle qui est jouée.
	_game.new_game()
	assert_str(_game.campaign.id).is_equal("freeport")


## La reprise retrouve la campagne de la sauvegarde ; une campagne inconnue,
## ou un passage qui n'est pas le sien, ne se reprend pas.
func test_restore_plays_the_saved_campaign() -> void:
	_game.new_game(_game.registry.campaign(&"freeport"))
	var saved := _game.run.to_dict()
	_game.new_game(_game.registry.campaign(&"goblins"))
	assert_bool(_game.restore(saved, false, [], "", &"dragons")).is_false()
	assert_bool(_game.restore(saved, false, [], "", &"goblins")).is_false()
	assert_str(_game.campaign.id).is_equal("goblins")
	assert_bool(_game.restore(saved, false, [], "", &"freeport")).is_true()
	assert_str(_game.campaign.id).is_equal("freeport")
	assert_str(_game.run.passage_id).is_equal("docks")


func test_no_game_before_new_game() -> void:
	assert_bool(_game.has_game()).is_false()
	assert_object(_game.passage()).is_null()
	assert_array(_game.party).is_empty()


func test_a_weapon_found_in_a_fight_is_kept_for_the_next_one() -> void:
	_game.new_game()
	var fighter := _survivor(8)
	Inventory.keep_found(fighter, DataRegistry.default().item(&"dagger"), 1)
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(fighter))
	assert_dict(_game.party[0].extra_items).is_equal({&"dagger": 1})
	var next := Combatant.new(_game.party_definitions()[0], Combatant.Side.PLAYER)
	_game.party[0].apply_to(next)
	assert_int(Inventory.carried(next, next.weapon_by_id(&"dagger"))).is_equal(1)


func test_defeat_without_defeat_passage_stays_on_the_fight_without_saving() -> void:
	var count := [0]
	_game.new_game()
	_game.progress_changed.connect(func() -> void: count[0] += 1)
	_game.complete_combat(GameStateScript.Outcome.DEFEAT)
	assert_int(_game.run.status()).is_equal(StoryRun.Status.DEFEATED)
	assert_int(count[0]).is_equal(0)
	assert_int(_game.party[0].hp).is_equal(12)
	# « Réessayer » relance le même combat, avec le groupe d'avant.
	_game.run.retry()
	assert_int(_game.run.status()).is_equal(StoryRun.Status.FIGHTING)
	assert_str(_game.run.passage_id).is_equal("intro")


func test_victory_keeps_remaining_hp_then_a_short_rest() -> void:
	_game.new_game()
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(_survivor(3, 0, false)))
	assert_str(_game.run.passage_id).is_equal("after_ambush")
	# Le repos court attend le choix du joueur. Seul le Guerrier, blessé,
	# peut dépenser son dé de vie.
	assert_int(_game.run.status()).is_equal(StoryRun.Status.RESTING)
	assert_array(_game.rest_candidates()).contains_exactly([0])
	assert_int(_game.party[0].hp).is_equal(3)
	# Dé de vie du Guerrier : 6.
	_game.story_dice = FixedDice.new([6] as Array[int])
	var report := _game.take_short_rest([true, false] as Array[bool])
	assert_int(_game.run.status()).is_equal(StoryRun.Status.CHOOSING)
	# Dé de vie 6 + CON 2, et un Second souffle revient. L'Inspiration
	# héroïque, elle, attend un repos long.
	assert_int(_game.party[0].hp).is_equal(11)
	assert_int(_game.party[0].hit_dice).is_equal(0)
	assert_int(_game.party[0].uses_left(Feature.SECOND_WIND)).is_equal(1)
	assert_bool(_game.party[0].uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()
	assert_int(report.size()).is_equal(2)
	assert_int(report[0].healed).is_equal(8)
	# Le Roublard, intact, ne dépense rien.
	assert_int(report[1].hit_die_roll).is_equal(0)


func test_short_rest_without_spending_the_hit_die() -> void:
	_game.new_game()
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(_survivor(3, 0, false)))
	var report := _game.take_short_rest([false, false] as Array[bool])
	# Il garde son dé de vie pour plus tard ; Second souffle revient quand même.
	assert_int(_game.party[0].hp).is_equal(3)
	assert_int(_game.party[0].hit_dice).is_equal(1)
	assert_int(_game.party[0].uses_left(Feature.SECOND_WIND)).is_equal(1)
	assert_int(report[0].hit_die_roll).is_equal(0)


## Le Roublard fouille, aidé du Guerrier (avantage) : 12 et 3, 12 + 5 = 17
## contre DD 10. Il trouve la baguette et ses sept charges.
func test_a_successful_search_finds_the_wand_for_the_rogue() -> void:
	_after_the_ambush()
	assert_dict(_game.party[1].extra_items).is_empty()
	_game.story_dice = FixedDice.new([12, 3] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 1)
	assert_str(_game.run.passage_id).is_equal("wand_found")
	assert_dict(_game.party[1].extra_items).is_equal({&"wand_of_magic_missiles": 1})
	assert_dict(_game.party[1].item_charges).is_equal({&"wand_of_magic_missiles": 7})
	assert_dict(_game.party[0].extra_items).is_empty()
	var rogue := Combatant.new(_game.party_definitions()[1], Combatant.Side.PLAYER)
	_game.party[1].apply_to(rogue)
	assert_object(MagicAction.magic_item_of(rogue)).is_not_null()


## 2 et 3, 3 + 5 = 8 contre DD 10 : rien. Le Roublard n'a pas d'Inspiration
## héroïque ; la Chance ne relance qu'un 1.
func test_a_failed_search_leaves_without_the_wand() -> void:
	_after_the_ambush()
	_game.story_dice = FixedDice.new([2, 3] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 1)
	assert_str(_game.run.passage_id).is_equal("nothing_found")
	assert_dict(_game.party[1].extra_items).is_empty()
	assert_bool(_game.run.last_check.is_success()).is_false()


## Le test attend la réponse du joueur : rien n'est sauvegardé avant
## qu'il soit fini. Le Guerrier rate (1 et 1, 1 + 3) et son Inspiration
## héroïque lui propose de relancer.
func test_a_test_waiting_for_an_answer_is_not_saved() -> void:
	_after_the_ambush()
	var count := [0]
	_game.progress_changed.connect(func() -> void: count[0] += 1)
	_game.story_dice = FixedDice.new([1, 1, 15] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 0)
	assert_int(_game.run.status()).is_equal(StoryRun.Status.TESTING)
	assert_int(_game.run.check.question).is_equal(StoryTest.Question.INSPIRATION)
	assert_int(count[0]).is_equal(0)
	_game.answer(true)
	assert_str(_game.run.passage_id).is_equal("wand_found")
	assert_int(count[0]).is_equal(1)


func test_both_approaches_lead_to_the_band() -> void:
	_after_the_ambush()
	_game.story_dice = FixedDice.new([12, 3] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 1)
	_game.choose(_choice("Monter tout droit"), 0)
	assert_str(_game.run.passage_id).is_equal("goblin_band")
	assert_int(_game.run.status()).is_equal(StoryRun.Status.FIGHTING)


## La crête ratée : l'éboulement. Rien n'est sauvegardé tant que les jets
## ne sont pas finis (la Roublarde, aidée, rate : 2 et 2). Le Guerrier rate (3 + 1) et garde son Inspiration, la
## Roublarde réussit (15 + 5) ; 4 dégâts pour le Guerrier.
func test_the_rockfall_is_saved_only_once_settled() -> void:
	_after_the_ambush()
	var count := [0]
	_game.progress_changed.connect(func() -> void: count[0] += 1)
	_game.story_dice = FixedDice.new([12, 3, 2, 2, 3, 15, 4] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 1)
	_game.choose(_choice("Longer la crête"), 1)
	assert_str(_game.run.passage_id).is_equal("ridge_seen")
	assert_int(_game.run.status()).is_equal(StoryRun.Status.SAVING)
	assert_int(count[0]).is_equal(1)
	_game.save_against_hazard()
	assert_int(_game.run.check.question).is_equal(StoryTest.Question.INSPIRATION)
	_game.answer(false)
	_game.save_against_hazard()
	assert_int(_game.run.status()).is_equal(StoryRun.Status.FIGHTING)
	assert_int(count[0]).is_equal(2)
	assert_int(_game.party[0].hp).is_equal(8)
	assert_int(_game.party[1].hp).is_equal(_game.party_definitions()[1].max_hp)


func test_the_last_passage_ends_the_story() -> void:
	_after_the_ambush()
	_game.story_dice = FixedDice.new([2, 3] as Array[int])
	_game.choose(_choice("Fouiller les caisses"), 1)
	_game.choose(_choice("Monter tout droit"), 0)
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(_survivor(7)))
	assert_str(_game.run.passage_id).is_equal("victory")
	assert_int(_game.run.status()).is_equal(StoryRun.Status.ENDED)
	assert_bool(_game.has_game()).is_true()
	_game.complete_story()
	assert_bool(_game.story_completed).is_true()
	assert_bool(_game.has_game()).is_false()


func test_progress_changed_is_emitted_on_each_new_passage() -> void:
	var count := [0]
	_game.progress_changed.connect(func() -> void: count[0] += 1)
	_game.new_game()
	_game.complete_combat(GameStateScript.Outcome.VICTORY, _survivors(_survivor(12)))
	_game.take_short_rest([false, false] as Array[bool])
	assert_int(count[0]).is_equal(3)


func test_restore_refuses_a_save_that_is_not_this_game() -> void:
	_game.new_game()
	var saved := _game.run.to_dict()
	var stranger := saved.duplicate(true)
	(stranger["party"] as Array).pop_back()
	assert_bool(_game.restore(stranger, false)).is_false()
	var lost := saved.duplicate(true)
	lost["passage"] = "chapitre_inexistant"
	assert_bool(_game.restore(lost, false)).is_false()
	assert_bool(_game.restore(saved, false, [&"goblin_warrior", &"dragon"] as Array[StringName])).is_true()
	assert_array(_game.known_monsters).contains_exactly([&"goblin_warrior"])
