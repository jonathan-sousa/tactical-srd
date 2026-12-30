## La campagne de Freeport (docs/freeport-decoupage.md), parties I et II :
## l'arrivée sur les quais, la presse, la défaite qui mène à la cale, l'offre
## d'Egil, ses réponses, la Plume du Lettré, puis l'enquête (la maison de
## Lucius, le Bloody Vengeance, le temple) et les Boucliers jaunes. Partie
## III : les deux pistes, la maison murée, la cave à vin, le carrefour, la
## grotte des hommes-serpents, la salle d'initiation, le trésor et la
## bibliothèque.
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
## pièces chacun quand il accepte, jusqu'au butin des souterrains. Refuser ne fait que remettre l'offre au
## lendemain.
func test_egil_pays_ten_gold_each_on_acceptance() -> void:
	assert_int(_start().gold).is_equal(0)
	var gains := {}
	for passage in _campaign.passages:
		for effect in passage.effects:
			if effect.kind == StoryEffect.Kind.GAIN_GOLD:
				gains[passage.id] = effect.gold
	# Puis, dans les souterrains, le butin de la secte (scènes 14 et 15) ;
	# à la fin, le reste du salaire (40 po chacun).
	var expected := {
		&"offer_accepted": 40,
		&"altar_looted": 110,
		&"chests_unlocked": 1660,
		&"chests_smashed": 1660,
		&"egil_reunion": 160,
	}
	assert_dict(gains).is_equal(expected)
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


## L'enquête : trois lieux, une visite chacun, et le phare, où il n'y a rien.
## Le soir, et l'embuscade, ne tombent qu'une fois les trois lieux vus.
func test_the_investigation_visits_three_places_before_sunset() -> void:
	var run := _start()
	run.enter(&"investigation")
	var places := ["lucius_house", "vengeance", "temple"]
	assert_array(_targets(run)).contains_exactly(places + ["lighthouse"])
	for place: String in places:
		run.enter(StringName(place))
		run.enter(&"investigation")
		assert_bool(_targets(run).has(place)).override_failure_message(place).is_false()
	assert_array(_targets(run)).contains_exactly(["lighthouse", "sunset"])
	assert_str(_campaign.passage(&"lighthouse").choices[0].target).is_equal("investigation")


## Scène 6 : Investigation DD 15, la liste « à faire » ; DD 20 au bureau, une
## fois la liste trouvée, le journal ; Perception DD 15 à la cave. Les
## drapeaux de la fouille s'effacent en sortant.
func test_lucius_house_hides_a_list_and_a_diary() -> void:
	var run := _start()
	run.enter(&"lucius_house")
	run.enter(&"house")
	var search := run.choices()[0]
	assert_str(search.skill).is_equal(CharacterDef.INVESTIGATION)
	assert_int(search.dc).is_equal(15)
	assert_str(search.success_passage).is_equal("house_list")
	run.enter(&"house_list")
	assert_array(run.handouts).contains_exactly([&"lucius_list"])
	run.enter(&"house")
	var desk := run.choices()[0]
	assert_str(desk.skill).is_equal(CharacterDef.INVESTIGATION)
	assert_int(desk.dc).is_equal(20)
	run.enter(StringName(desk.success_passage))
	assert_array(run.handouts).contains_exactly([&"lucius_list", &"lucius_diary"])
	var cellar := _campaign.passage(&"house_basement").choices[0]
	assert_str(cellar.skill).is_equal(CharacterDef.PERCEPTION)
	assert_int(cellar.dc).is_equal(15)
	run.enter(&"house_left")
	assert_array(run.flags).contains_exactly([&"house_visited"])


## Scène 7 : Persuasion DD 15 sur les quais ; Discrétion DD 15 pour monter à
## bord, des flèches (Dextérité DD 12, 1d6 perforants) si l'on est vu ;
## l'assaut reste du récit ; Scarbelly parle pour 10 po et donne le billet.
func test_the_bloody_vengeance_stays_a_story() -> void:
	var wharf := _campaign.passage(&"wharf").choices
	assert_str(wharf[0].skill).is_equal(CharacterDef.PERSUASION)
	assert_int(wharf[0].dc).is_equal(15)
	assert_str(wharf[3].skill).is_equal(CharacterDef.STEALTH)
	assert_int(wharf[3].dc).is_equal(15)
	var arrows := _campaign.passage(&"board_failure").effects[1]
	assert_int(arrows.kind).is_equal(StoryEffect.Kind.SAVING_THROW)
	assert_int(arrows.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(arrows.dc).is_equal(12)
	assert_str(arrows.damage).is_equal("1d6")
	assert_int(arrows.damage_type).is_equal(DamageType.Type.PIERCING)
	for passage in _campaign.passages:
		if passage.id in [&"vengeance", &"wharf_assault", &"board_failure"]:
			assert_object(passage.encounter).is_null()
	var run := _start()
	run.gold = 40
	run.enter(&"scarbelly_tavern")
	var bribe := run.choices()[0]
	assert_int(bribe.cost).is_equal(10)
	run.choose(bribe, 0, Dice.seeded(1))
	assert_int(run.gold).is_equal(30)
	assert_array(run.handouts).contains_exactly([&"lucius_note"])
	run.enter(&"scarbelly_tavern")
	assert_array(_targets(run)).contains_exactly(["wharf"])
	run.enter(&"wharf_left")
	assert_array(run.flags).is_empty()


## Scène 9 : au coucher du soleil, les Boucliers jaunes tendent une
## embuscade (un épéiste de moins que dans l'aventure, F3.2) ; ils frappent
## pour tuer et fuient à la chute de Rittoro. Perdu,
## l'histoire s'arrête (pas de passage de défaite).
func test_the_yellow_shields_ambush_at_sunset() -> void:
	var sunset := _campaign.passage(&"sunset")
	var ambush := _registry.encounter(&"yellow_shields")
	assert_object(sunset.encounter).is_same(ambush)
	assert_bool(ambush.ambush).is_true()
	assert_bool(ambush.lethal).is_true()
	assert_object(ambush.leader).is_same(_registry.character(&"rittoro"))
	assert_str(sunset.victory_passage).is_equal("shields_routed")
	assert_str(sunset.defeat_passage).is_empty()
	var ids: Array[String] = []
	for placement in ambush.enemies:
		ids.append(str(placement.character.id))
	assert_array(ids).contains_exactly_in_any_order(
		["rittoro", "yellow_shield", "belko", "yellow_shield_archer", "yellow_shield_archer"]
	)


## Sur Rittoro, l'adresse du Goéland noir et la dague de Lucius (une fois) ;
## Intimidation DD 10 : il nomme Enzo.
func test_rittoro_carries_an_address_and_lucius_dagger() -> void:
	var run := _start()
	run.enter(&"shields_routed")
	assert_array(run.handouts).contains_exactly([&"rittoro_address"])
	assert_bool(run.carries(&"lucius_dagger")).is_true()
	run.enter(&"ambush_aftermath")
	var question := run.choices()[0]
	assert_str(question.skill).is_equal(CharacterDef.INTIMIDATION)
	assert_int(question.dc).is_equal(10)
	run.enter(StringName(question.success_passage))
	assert_bool(run.flags.has(&"enzo_named")).is_true()
	run.enter(&"ambush_aftermath")
	assert_array(_targets(run)).contains_exactly(["part_two_end"])


## Après les Boucliers jaunes, une nuit à l'auberge : les quatre prétirés
## passent au niveau 2 (une fiche par niveau), puis prennent un repos long.
func test_the_party_reaches_level_two_after_the_yellow_shields() -> void:
	var run := _start()
	run.party[3].resources[Feature.SPELLCASTING] = 0
	run.enter(&"part_two_end")
	var ids: Array[StringName] = []
	for definition in run.definitions:
		ids.append(definition.id)
		assert_int(definition.level).is_equal(2)
	assert_array(ids).contains_exactly([&"thorgrim_lvl2", &"rollo_lvl2", &"alaina_lvl2", &"malevir_lvl2"])
	assert_bool(run.long_rest_pending).is_true()
	assert_int(run.party[3].resources[Feature.SPELLCASTING]).is_equal(1)
	run.long_rest(Dice.seeded(1))
	assert_int(run.party[3].resources[Feature.SPELLCASTING]).is_equal(3)
	assert_int(run.party[1].hp).is_equal(20)
	assert_array(_targets(run)).contains_exactly(["morning"])


## Scène 8 : Milos refuse l'accès au grand prêtre, mais répond à neuf
## questions (celle des livres suit celle du retour de Lucius) ; les habitués
## se taisent, insister fait expulser le groupe ; forcer le passage aussi.
## Comme chez Egil, une question posée disparaît ; celle des livres, une fois
## qu'on a demandé à les voir.
func test_milos_answers_nine_questions() -> void:
	var run := _start()
	run.enter(&"milos_questions")
	assert_int(_questions(run).size()).is_equal(8)
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	assert_str(run.passage_id).is_equal("milos_questions")
	assert_int(_questions(run).size()).is_equal(7)
	run.enter(&"milos_books")
	run.choose(run.choices()[1], 0, Dice.seeded(1))
	assert_int(_questions(run).size()).is_equal(7)
	run.enter(&"milos_books")
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	run.choose(run.choices()[0], 0, Dice.seeded(1))
	assert_str(run.passage_id).is_equal("milos_questions")
	assert_int(_questions(run).size()).is_equal(6)
	assert_str(_campaign.passage(&"milos_books").choices[0].target).is_equal("milos_books_hidden")
	assert_str(_campaign.passage(&"temple_regulars").choices[0].target).is_equal("temple_expelled")
	for id: StringName in [&"temple_expelled", &"temple_force"]:
		assert_str(_campaign.passage(id).choices[0].target).is_equal("investigation")


## Scène 10 : deux pistes vers la maison murée, Enzo au Goéland noir ou
## Milos au marché.
func test_two_leads_reach_the_walled_house() -> void:
	var run := _start()
	run.enter(&"morning")
	assert_array(_targets(run)).contains_exactly(["black_gull", "milos_tail"])
	for id: StringName in [&"enzo_confronted", &"enzo_followed", &"milos_house"]:
		assert_str(_campaign.passage(id).choices[0].target).override_failure_message(id).is_equal("walled_house")
	assert_str(_campaign.passage(&"enzo_caught").choices[0].target).is_equal("enzo_confronted")
	assert_str(_campaign.passage(&"milos_lost").choices[0].target).is_equal("black_gull")


## Au Goéland noir : le nom donné par Rittoro suffit à trouver Enzo ; sinon,
## Perception DD 10. Le suivre : Discrétion contre sa Perception passive
## (10, un Commoner) ; repéré, il détale et se fait rattraper.
func test_enzo_is_found_at_the_black_gull() -> void:
	var run := _start()
	run.enter(&"black_gull")
	assert_array(run.choices()).has_size(1)
	var look := run.choices()[0]
	assert_str(look.skill).is_equal(CharacterDef.PERCEPTION)
	assert_int(look.dc).is_equal(10)
	assert_str(look.success_passage).is_equal("enzo_spotted")
	run.flags.append(&"enzo_named")
	assert_array(_targets(run)).contains(["enzo_spotted"])
	for id: StringName in [&"enzo_spotted", &"enzo_leaving"]:
		var follow := _campaign.passage(id).choices[1]
		assert_str(follow.skill).is_equal(CharacterDef.STEALTH)
		assert_int(follow.dc).is_equal(10)
		assert_str(follow.failure_passage).is_equal("enzo_caught")


## Filer Milos : Discrétion contre sa Perception passive (11, le Cultist
## Fanatic) ; repéré, il prévient la secte. Puis Perception DD 12 pour ne
## pas le perdre.
func test_following_milos_may_alert_the_cult() -> void:
	var tail := _campaign.passage(&"milos_tail").choices[0]
	assert_str(tail.skill).is_equal(CharacterDef.STEALTH)
	assert_int(tail.dc).is_equal(11)
	assert_str(tail.failure_passage).is_equal("milos_noticed")
	var run := _start()
	run.enter(&"milos_noticed")
	assert_bool(run.flags.has(&"cult_alerted")).is_true()
	var sight := run.choices()[0]
	assert_str(sight.skill).is_equal(CharacterDef.PERCEPTION)
	assert_int(sight.dc).is_equal(12)
	assert_str(sight.failure_passage).is_equal("milos_lost")


## Scène 11 : crocheter la serrure (Escamotage DD 15, comme les outils de
## voleur du SRD) ou enfoncer la porte, qui alerte la secte ; une fois,
## Perception DD 20 pour voir les fondations anciennes.
func test_the_walled_house_opens_quietly_or_loudly() -> void:
	var run := _start()
	run.enter(&"walled_house")
	var lock := run.choices()[0]
	assert_str(lock.skill).is_equal(CharacterDef.SLEIGHT_OF_HAND)
	assert_int(lock.dc).is_equal(15)
	assert_str(lock.success_passage).is_equal("house_inside")
	assert_str(_campaign.passage(&"lock_resists").choices[0].target).is_equal("door_forced")
	run.enter(&"door_forced")
	assert_bool(run.flags.has(&"cult_alerted")).is_true()
	run.enter(&"house_inside")
	assert_int(run.choices()[0].dc).is_equal(20)
	run.enter(&"walls_nothing")
	run.enter(&"house_inside")
	assert_array(_targets(run)).contains_exactly(["wine_cellar"])


## Scène 12 : Survie DD 20 pour les traces, tant que le groupe n'a pas tout
## piétiné ; Investigation DD 15 pour le loquet ; à défaut, la hache, qui
## alerte la secte. Tous les chemins ouvrent le passage.
func test_the_wine_cellar_hides_the_passage() -> void:
	var run := _start()
	run.enter(&"wine_cellar")
	var tracks := run.choices()[0]
	assert_str(tracks.skill).is_equal(CharacterDef.SURVIVAL)
	assert_int(tracks.dc).is_equal(20)
	var sound := run.choices()[1]
	assert_str(sound.skill).is_equal(CharacterDef.INVESTIGATION)
	assert_int(sound.dc).is_equal(15)
	run.enter(&"cellar_trampled")
	run.enter(&"wine_cellar")
	assert_array(run.choices()).has_size(1)
	run.enter(&"cellar_axes")
	assert_bool(run.flags.has(&"cult_alerted")).is_true()
	for id: StringName in [&"cellar_tracks", &"cellar_latch", &"cellar_axes"]:
		assert_str(_campaign.passage(id).choices[0].target).override_failure_message(id).is_equal("cellar_open")
	assert_str(_campaign.passage(&"cellar_open").choices[0].target).is_equal("crossroads")


## Scène 13 : la fosse couverte (Investigation DD 20 pour la voir ; sinon
## Rollo, en tête, fait une sauvegarde de Dextérité DD 15, 1d6 de chute).
## Puis les hommes-serpents : cinq, en embuscade, si la secte est alertée ;
## trois, qui arrivent, sinon.
func test_the_crossroads_hides_a_pit_and_the_serpent_people() -> void:
	var look := _campaign.passage(&"crossroads").choices[0]
	assert_str(look.skill).is_equal(CharacterDef.INVESTIGATION)
	assert_int(look.dc).is_equal(20)
	assert_str(look.success_passage).is_equal("pit_found")
	assert_str(look.failure_passage).is_equal("pit_fall")
	var pit := _campaign.passage(&"pit_fall").effects[0]
	assert_int(pit.kind).is_equal(StoryEffect.Kind.SAVING_THROW)
	assert_int(pit.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(pit.dc).is_equal(15)
	assert_str(pit.damage).is_equal("1d6")
	assert_str(pit.to).is_equal("rollo_lvl2")
	var run := _start()
	run.enter(&"pit_found")
	assert_array(_targets(run)).contains_exactly(["serpent_crossroads"])
	run.flags.append(&"cult_alerted")
	assert_array(_targets(run)).contains_exactly(["serpent_ambush"])
	var ambush := _campaign.passage(&"serpent_ambush").encounter
	assert_bool(ambush.ambush).is_true()
	assert_int(ambush.enemies.size()).is_equal(5)
	var arrival := _campaign.passage(&"serpent_crossroads").encounter
	assert_bool(arrival.ambush).is_false()
	assert_int(arrival.enemies.size()).is_equal(3)
	for encounter: EncounterDef in [ambush, arrival]:
		assert_object(encounter.enemies[0].character).is_same(_registry.character(&"serpent_degenerate"))


## Scène 17 : la grotte des dégénérés, par leur tunnel ; on revient au
## carrefour, d'où partent aussi les portes de l'est et du nord.
func test_the_serpent_tunnel_leads_to_their_cave() -> void:
	var run := _start()
	run.enter(&"serpents_slain")
	assert_array(_targets(run)).contains_exactly(["degenerate_cave", "initiation_chamber", "north_corridor"])
	run.enter(&"degenerate_cave")
	assert_array(_targets(run)).contains_exactly(["intersection"])
	run.enter(&"intersection")
	assert_array(_targets(run)).contains_exactly(["degenerate_cave", "initiation_chamber", "north_corridor"])


## Scène 14 : la salle d'initiation. Examiner la table, et emporter les
## chandeliers et les encensoirs (110 po) ; Religion DD 15 pour se rappeler
## l'Innommable ; le gong, une fois : chacun fait une sauvegarde de Sagesse
## DD 15, ou subit 1d6 dégâts psychiques.
func test_the_initiation_chamber() -> void:
	var run := _start()
	run.enter(&"initiation_chamber")
	assert_array(_targets(run)).contains_exactly(["initiation_table", "", "gong_struck", "intersection"])
	var recall := run.choices()[1]
	assert_str(recall.skill).is_equal(CharacterDef.RELIGION)
	assert_int(recall.dc).is_equal(15)
	assert_str(recall.success_passage).is_equal("unspeakable_recalled")
	assert_str(recall.failure_passage).is_equal("unspeakable_forgotten")
	run.enter(&"initiation_table")
	assert_array(_targets(run)).contains_exactly(["altar_looted", "initiation_chamber"])
	var gold := run.gold
	run.enter(&"altar_looted")
	assert_int(run.gold).is_equal(gold + 110)
	run.enter(&"initiation_chamber")
	assert_array(_targets(run)).contains_exactly(["", "gong_struck", "intersection"])
	var gong := _campaign.passage(&"gong_struck").effects[1]
	assert_int(gong.kind).is_equal(StoryEffect.Kind.SAVING_THROW)
	assert_int(gong.ability).is_equal(Abilities.Ability.WISDOM)
	assert_int(gong.dc).is_equal(15)
	assert_str(gong.damage).is_equal("1d6")
	assert_int(gong.damage_type).is_equal(DamageType.Type.PSYCHIC)
	assert_str(gong.to).is_empty()
	run.flags.append(&"gong_struck")
	assert_array(_targets(run)).contains_exactly(["", "intersection"])


## Scène 15 : le trésor et ses quatre squelettes ; puis les coffres
## (Escamotage DD 15, sinon on les brise et la potion se perd) : 1 660 po,
## le bouclier +1 pour Thorgrim, la potion pour Rollo ; derrière les
## tentures, la lance +1, pour Thorgrim.
func test_the_treasury_and_its_chests() -> void:
	var run := _start()
	# Le groupe passe au niveau 2 ; on saute le repos qui suit.
	run.enter(&"part_two_end")
	run.rest_pending = false
	run.long_rest_pending = false
	run.enter(&"north_corridor")
	assert_array(_targets(run)).contains(["treasury"])
	var fight := _campaign.passage(&"treasury")
	assert_object(fight.encounter).is_same(_registry.encounter(&"skeleton_treasury"))
	assert_int(fight.encounter.enemies.size()).is_equal(4)
	assert_object(fight.encounter.enemies[0].character).is_same(_registry.character(&"skeleton"))
	assert_str(fight.victory_passage).is_equal("treasury_room")
	run.enter(&"treasury_room")
	run.enter(&"north_corridor")
	assert_array(_targets(run)).contains(["treasury_room"])
	assert_array(_targets(run)).not_contains(["treasury"])
	run.enter(&"treasury_room")
	var lock := run.choices()[0]
	assert_str(lock.skill).is_equal(CharacterDef.SLEIGHT_OF_HAND)
	assert_int(lock.dc).is_equal(15)
	assert_str(lock.success_passage).is_equal("chests_unlocked")
	assert_str(lock.failure_passage).is_equal("chests_smashed")
	var gold := run.gold
	run.enter(&"chests_unlocked")
	run.enter(&"treasury_curtains")
	assert_int(run.gold).is_equal(gold + 1660)
	var thorgrim := run.party[0]
	assert_str(thorgrim.id).is_equal("thorgrim_lvl2")
	assert_str(thorgrim.shield).is_equal("shield_plus_one")
	assert_bool(thorgrim.extra_items.has(&"spear_plus_one")).is_true()
	assert_bool(run.party[1].extra_items.has(&"potion_of_healing")).is_true()
	run.enter(&"treasury_room")
	assert_array(_targets(run)).contains_exactly(["north_corridor"])
	var smashed: Array[StringName] = []
	for effect in _campaign.passage(&"chests_smashed").effects:
		smashed.append(effect.item.id if effect.item != null else &"")
	assert_array(smashed).not_contains([&"potion_of_healing"])


## Scène 16 : la bibliothèque de Milos, une fois ; Thorgrim peut lire le
## Livre de l'Innommable (sauvegarde de Sagesse DD 15, 2d6 dégâts
## psychiques), et la lettre de N'Tal rejoint les aides de jeu.
func test_the_library_and_the_letter_of_ntal() -> void:
	var run := _start()
	run.enter(&"part_two_end")
	run.rest_pending = false
	run.long_rest_pending = false
	run.enter(&"north_corridor")
	assert_array(_targets(run)).contains(["library"])
	run.enter(&"library")
	assert_array(_targets(run)).contains_exactly(["unspeakable_book", "library_desk"])
	var book := _campaign.passage(&"unspeakable_book").effects[0]
	assert_int(book.kind).is_equal(StoryEffect.Kind.SAVING_THROW)
	assert_int(book.ability).is_equal(Abilities.Ability.WISDOM)
	assert_int(book.dc).is_equal(15)
	assert_str(book.damage).is_equal("2d6")
	assert_int(book.damage_type).is_equal(DamageType.Type.PSYCHIC)
	assert_str(book.to).is_equal("thorgrim_lvl2")
	assert_str(_campaign.passage(&"unspeakable_book").choices[0].target).is_equal("library_desk")
	run.enter(&"library_desk")
	assert_array(run.handouts).contains([&"ntal_letter"])
	assert_array(_targets(run)).contains_exactly(["north_corridor"])
	run.enter(&"north_corridor")
	assert_array(_targets(run)).contains(["library_after"])
	assert_array(_targets(run)).not_contains(["library"])


## Scènes 18 et 19 : la porte double mène au temple et au combat contre
## Milos ; vaincu, il se révèle homme-serpent. Lucius se soigne (Médecine
## DD 10, ou une prière de Thorgrim), Egil paie le reste (40 po chacun), et
## l'histoire finit.
func test_the_temple_lucius_and_the_end() -> void:
	var run := _start()
	run.enter(&"part_two_end")
	run.rest_pending = false
	run.long_rest_pending = false
	run.enter(&"north_corridor")
	assert_array(_targets(run)).contains(["unspeakable_temple"])
	var temple := _campaign.passage(&"unspeakable_temple")
	assert_str(temple.encounter.id).is_equal("serpent_temple")
	var guards: Array[String] = []
	for placement in temple.encounter.enemies:
		guards.append(str(placement.character.id))
	# Un servant de plus que dans l'aventure (F3.2, l'équilibrage).
	assert_array(guards).contains_exactly_in_any_order(["milos", "temple_servant", "temple_servant", "temple_servant"])
	assert_str(temple.victory_passage).is_equal("milos_unmasked")
	assert_str(temple.defeat_passage).is_empty()
	run.enter(&"milos_unmasked")
	assert_array(_targets(run)).contains_exactly(["lucius_found"])
	run.enter(&"lucius_found")
	var bandage := _campaign.passage(&"lucius_found").choices[0]
	assert_str(bandage.skill).is_equal(CharacterDef.MEDICINE)
	assert_int(bandage.dc).is_equal(10)
	assert_str(bandage.success_passage).is_equal("lucius_awake")
	assert_str(bandage.failure_passage).is_equal("lucius_failing")
	assert_str(_campaign.passage(&"lucius_found").choices[1].target).is_equal("lucius_awake")
	run.enter(&"lucius_failing")
	assert_array(_targets(run)).contains_exactly(["lucius_awake"])
	run.enter(&"lucius_awake")
	assert_array(_targets(run)).contains_exactly(["egil_reunion"])
	var gold := run.gold
	run.enter(&"egil_reunion")
	assert_int(run.gold).is_equal(gold + 160)
	run.enter(&"the_end")
	assert_bool(_campaign.passage(&"the_end").is_end()).is_true()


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


func _targets(run: StoryRun) -> Array[String]:
	var targets: Array[String] = []
	for choice in run.choices():
		targets.append(str(choice.target))
	return targets


func _questions(run: StoryRun) -> Array[String]:
	return _texts(run).filter(func(text: String) -> bool: return text.ends_with("?"))
