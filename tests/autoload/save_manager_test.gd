## Sauvegarde JSON : aller-retour, fichier corrompu, version inconnue,
## écriture atomique. Chaque test écrit dans son propre fichier de test,
## jamais dans la vraie sauvegarde du joueur.
extends GdUnitTestSuite

const SaveManagerScript := preload("res://autoload/save_manager.gd")
const GameStateScript := preload("res://autoload/game_state.gd")
const TestFiles := preload("res://tests/helpers/test_files.gd")
## Sauvegardes de référence (voir tests/fixtures/saves/README.md).
const SAVE_1_0_0 := "res://tests/fixtures/saves/save-v1-1.0.0.json"
const SAVE_1_2_0 := "res://tests/fixtures/saves/save-v2-1.2.0.json"
const SAVE_1_4_0 := "res://tests/fixtures/saves/save-v4-1.4.0.json"
const SAVE_1_7_3 := "res://tests/fixtures/saves/save-v5-1.7.3.json"
const SAVE_1_8_0 := "res://tests/fixtures/saves/save-v6-1.8.0.json"
const SAVE_1_10_0 := "res://tests/fixtures/saves/save-v7-1.10.0.json"
const SAVE_1_12_0 := "res://tests/fixtures/saves/save-v8-1.12.0.json"
## Sauvegardes invalides, un champ mal formé chacune : toutes doivent être
## refusées. Pas un test paramétré de gdUnit4 : il relit lui-même le texte
## des paramètres et ne comprend pas la mise en forme de gdformat.
const INVALID_SAVES: Array[Dictionary] = [
	{"version": 1},
	{"version": "1", "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": 12}},
	{"version": 1, "story_step": 3, "player": {"def_id": "fighter_lvl1", "hp_current": 12}},
	{"version": 1, "story_step": "intro", "player": "fighter"},
	{"version": 1, "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": "beaucoup"}},
	{"version": 1, "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": 2.5}},
	{"version": 1, "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": -4}},
	{"version": 1, "story_step": "intro", "player": {"def_id": "fighter_lvl1", "hp_current": 0}},
	{
		"version": 2,
		"story_step": "intro",
		"player": {"def_id": "fighter_lvl1", "hp_current": 12, "heroic_inspiration": true}
	},
	{
		"version": 2,
		"story_step": "intro",
		"player": {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": -1, "heroic_inspiration": true}
	},
	{
		"version": 2,
		"story_step": "intro",
		"player": {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": "oui"}
	},
	{
		"version": 1,
		"story_step": "intro",
		"story_completed": "oui",
		"player": {"def_id": "fighter_lvl1", "hp_current": 12}
	},
	{"version": 3, "story_step": "intro", "party": []},
	{
		"version": 3,
		"story_step": "intro",
		"party": {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}
	},
	{
		"version": 3,
		"story_step": "intro",
		"party":
		[{"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}, "voleur"]
	},
	{
		"version": 3,
		"story_step": "intro",
		"player": {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}
	},
	# En v6, les capacités s'écrivent dans `resources` : les anciennes clés
	# ne se lisent plus.
	{
		"version": 6,
		"story_step": "intro",
		"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}]
	},
	{
		"version": 6,
		"story_step": "intro",
		"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {"second_wind": "deux"}}]
	},
	# En v7, la partie du récit (StoryRun.to_dict) remplace l'étape.
	{"version": 7, "story_step": "intro", "party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]},
	{"version": 7, "story": "intro"},
	{
		"version": 7,
		"story":
		{
			"passage": 3,
			"flags": [],
			"history": [],
			"rest_pending": false,
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [3],
			"history": [],
			"rest_pending": false,
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": "intro",
			"rest_pending": false,
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": [],
			"rest_pending": "oui",
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{"version": 7, "story": {"passage": "intro", "flags": [], "history": [], "rest_pending": false, "party": []}},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": [],
			"rest_pending": false,
			"gold": 0,
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": [],
			"rest_pending": false,
			"long_rest_pending": false,
			"gold": "dix",
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	# Les aides de jeu reçues : une liste de noms, toujours présente.
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": [],
			"rest_pending": false,
			"long_rest_pending": false,
			"gold": 0,
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
	{
		"version": 7,
		"story":
		{
			"passage": "intro",
			"flags": [],
			"history": [],
			"rest_pending": false,
			"long_rest_pending": false,
			"gold": 0,
			"handouts": [3],
			"party": [{"def_id": "fighter_lvl1", "hp_current": 12, "resources": {}}]
		}
	},
]

var _saves: SaveManagerScript
var _path := TestFiles.user_path("save_manager.json")
## Fichier de l'écriture atomique d'un texte, dans un dossier à créer.
var _text_path := TestFiles.user_path("save_manager_dir/nested/text.json")


## Disque plein simulé : seule la moitié du texte est écrite, sans erreur
## signalée par l'écriture elle-même.
class TruncatingSaveManager:
	extends SaveManagerScript

	func _store(file: FileAccess, bytes: PackedByteArray) -> bool:
		return file.store_buffer(bytes.slice(0, bytes.size() >> 1))


func before_test() -> void:
	_cleanup()
	_saves = auto_free(SaveManagerScript.new())
	_saves.path = _path


func after_test() -> void:
	_cleanup()


func _cleanup() -> void:
	for file: String in [_path, _path + ".tmp", _text_path, _text_path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	for dir: String in [_text_path.get_base_dir(), _text_path.get_base_dir().get_base_dir()]:
		if DirAccess.dir_exists_absolute(dir):
			DirAccess.remove_absolute(dir)


func _write_raw(text: String) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _valid_save(overrides: Dictionary = {}) -> Dictionary:
	var save := {
		"version": 5,
		"pending_rest": false,
		"saved_at": "2026-11-17T09:30:00Z",
		"story_step": "goblin_ambush",
		"story_completed": false,
		"party":
		[
			{"def_id": "fighter_lvl1", "hp_current": 9, "second_wind_uses": 1, "heroic_inspiration": false},
			{"def_id": "rogue_lvl1", "hp_current": 10, "second_wind_uses": 0, "heroic_inspiration": false},
		],
	}
	save.merge(overrides, true)
	return save


## La partie du récit lue dans la sauvegarde.
func _story() -> Dictionary:
	return _saves.data["story"]


# --- Lecture -------------------------------------------------------------------


func test_no_file_means_no_save() -> void:
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.NONE)
	assert_bool(_saves.has_save_file()).is_false()
	assert_bool(_saves.can_continue()).is_false()


func test_round_trip() -> void:
	assert_int(_saves.write(_valid_save())).is_equal(OK)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_str(_story()["passage"]).is_equal("intro")
	assert_int(_story()["party"][0]["hp_current"]).is_equal(9)
	assert_bool(_saves.can_continue()).is_true()


func test_corrupted_file_is_reported_without_crash() -> void:
	_write_raw("{ ceci n'est pas du JSON")
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.CORRUPT)
	assert_bool(_saves.can_continue()).is_false()
	assert_bool(_saves.has_save_file()).is_true()


func test_unknown_version_is_reported() -> void:
	_write_raw(JSON.stringify(_valid_save({"version": 99})))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.UNKNOWN_VERSION)
	assert_bool(_saves.can_continue()).is_false()


func test_fields_are_validated_one_by_one() -> void:
	for save: Dictionary in INVALID_SAVES:
		_write_raw(JSON.stringify(save))
		var message := "Sauvegarde acceptée : %s" % JSON.stringify(save)
		assert_int(_saves.reload()).override_failure_message(message).is_equal(SaveManagerScript.Status.CORRUPT)


func test_top_level_must_be_an_object() -> void:
	_write_raw("[1, 2, 3]")
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.CORRUPT)


func test_completed_story_cannot_be_continued() -> void:
	_saves.write(_valid_save({"story_step": "", "story_completed": true}))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_bool(_saves.can_continue()).is_false()
	assert_bool(_saves.has_save_file()).is_true()
	assert_bool(_saves.is_story_completed()).is_true()


func test_an_unreadable_save_is_no_completed_story() -> void:
	_write_raw("[1, 2, 3]")
	_saves.reload()
	assert_bool(_saves.is_story_completed()).is_false()


# --- Écriture ------------------------------------------------------------------


func test_write_is_atomic_and_leaves_no_temp_file() -> void:
	_saves.write(_valid_save())
	_saves.write(_valid_save({"story_step": "victory"}))
	assert_bool(FileAccess.file_exists(_path + ".tmp")).is_false()
	_saves.reload()
	assert_str(_story()["passage"]).is_equal("victory")


func test_stale_temp_file_does_not_break_loading() -> void:
	# Simule un plantage pendant une écriture : un .tmp à moitié écrit traîne.
	_saves.write(_valid_save())
	var tmp := FileAccess.open(_path + ".tmp", FileAccess.WRITE)
	tmp.store_string('{ "version": 1, "story')
	tmp.close()
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_str(_story()["passage"]).is_equal("intro")


func test_written_file_is_plain_json_with_version() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	game.new_game()
	_saves.write(SaveManagerScript.snapshot(game))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	assert_int(int(parsed["version"])).is_equal(SaveManagerScript.CURRENT_VERSION)
	assert_dict(parsed["story"]["party"][0]["resources"]).is_equal({"second_wind": 2.0, "heroic_inspiration": 1.0})


## L'écriture atomique sert aussi à l'enregistrement de combat : son dossier
## est créé au besoin, et aucun fichier temporaire ne reste.
func test_a_text_is_written_atomically_in_a_new_folder() -> void:
	assert_int(_saves.write_text(_text_path, "{}")).is_equal(OK)
	assert_int(_saves.write_text(_text_path, "[1]")).is_equal(OK)
	assert_str(FileAccess.get_file_as_string(_text_path)).is_equal("[1]")
	assert_bool(FileAccess.file_exists(_text_path + ".tmp")).is_false()


## Une écriture incomplète (disque plein) ne remplace pas l'ancien fichier :
## elle est signalée comme une erreur, et le fichier temporaire disparaît.
func test_an_incomplete_write_keeps_the_previous_file() -> void:
	assert_int(_saves.write_text(_text_path, "[1]")).is_equal(OK)
	var truncating: SaveManagerScript = auto_free(TruncatingSaveManager.new())
	assert_int(truncating.write_text(_text_path, "[1, 2, 3, 4]")).is_not_equal(OK)
	assert_str(FileAccess.get_file_as_string(_text_path)).is_equal("[1]")
	assert_bool(FileAccess.file_exists(_text_path + ".tmp")).is_false()


# --- Lien avec GameState -------------------------------------------------------


## Une partie sauvegardée par la 1.7.3 se reprend : étape, groupe, et ce que
## le Roublard a gardé de l'embuscade (baguette, charges, flèches), jusque
## dans le combat qui suit.
func test_save_written_by_1_7_3_is_restored() -> void:
	_write_raw(FileAccess.get_file_as_string(SAVE_1_7_3))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_str(game.run.passage_id).is_equal("goblin_band")
	assert_int(game.party.size()).is_equal(2)
	var rogue := game.party[1]
	assert_str(rogue.id).is_equal("rogue_lvl1")
	assert_int(rogue.extra_items[&"wand_of_magic_missiles"]).is_equal(1)
	assert_int(rogue.item_charges[&"wand_of_magic_missiles"]).is_equal(7)
	assert_int(rogue.ammunition[&"shortbow"]).is_equal(19)
	var state := CombatState.create_party(game.passage().encounter, game.party_definitions(), game.party)
	var wand := state.party()[1].item_by_id(&"wand_of_magic_missiles")
	assert_object(wand).is_not_null()
	assert_int(state.party()[1].quantity_of(&"wand_of_magic_missiles")).is_equal(7)
	assert_int(state.party()[1].quantity_of(&"shortbow")).is_equal(19)
	state.release()


## La migration v5 → v6 range les capacités par identifiant et renomme les
## objets gardés, sans rien perdre.
func test_save_written_by_1_7_3_is_migrated_to_resources() -> void:
	_write_raw(FileAccess.get_file_as_string(SAVE_1_7_3))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
	var fighter: Dictionary = _story()["party"][0]
	var rogue: Dictionary = _story()["party"][1]
	assert_dict(fighter["resources"]).is_equal({"second_wind": 2, "heroic_inspiration": 1})
	assert_dict(rogue["resources"]).is_equal({"second_wind": 0, "heroic_inspiration": 0})
	assert_dict(rogue["extra_items"]).is_equal({"wand_of_magic_missiles": 1})
	assert_dict(rogue["item_charges"]).is_equal({"wand_of_magic_missiles": 7})
	for legacy: String in ["second_wind_uses", "heroic_inspiration", "extra_weapons"]:
		assert_bool(rogue.has(legacy)).override_failure_message(legacy).is_false()
	# Reprise : le Roublard n'a aucune capacité qui compte ses utilisations,
	# il ne garde rien de ces anciennes valeurs.
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_dict(game.party[1].resources).is_empty()
	assert_dict(game.party[0].resources).is_equal({Feature.SECOND_WIND: 2, Feature.HEROIC_INSPIRATION: 1})


## Sauvegarde v6 écrite par la 1.8.0, sur la bande : elle se reprend au
## même passage, avec ce que le groupe avait trouvé.
func test_save_written_by_1_8_0_is_restored_at_the_same_passage() -> void:
	_write_raw(FileAccess.get_file_as_string(SAVE_1_8_0))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_str(game.run.passage_id).is_equal(_v6_step(SAVE_1_8_0))
	assert_array(game.run.history).contains_exactly([game.run.passage_id])
	assert_array(game.run.flags).is_empty()
	assert_int(game.party[1].extra_items[&"wand_of_magic_missiles"]).is_equal(1)


## Sauvegarde v7 écrite par la 1.10.0 : elle se relit, et se réécrit à
## l'identique (seule l'heure change), en v8 avec la campagne des gobelins.
func test_save_written_by_1_10_0_is_restored_and_written_back_identically() -> void:
	var text := FileAccess.get_file_as_string(SAVE_1_10_0)
	_write_raw(text)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_str(game.campaign.id).is_equal("goblins")
	var original: Dictionary = JSON.parse_string(text)
	# JSON ne connaît que des nombres à virgule.
	original["version"] = 8.0
	original["campaign"] = "goblins"
	var rewritten: Dictionary = JSON.parse_string(JSON.stringify(SaveManagerScript.snapshot(game)))
	rewritten["saved_at"] = original["saved_at"]
	assert_dict(rewritten).is_equal(original)


## Sauvegarde v8 sur Freeport (le jeune homme en robe remarqué, la presse à
## combattre) : elle reprend la campagne de Freeport, et se réécrit à
## l'identique.
func test_save_on_freeport_is_restored_and_written_back_identically() -> void:
	var text := FileAccess.get_file_as_string(SAVE_1_12_0)
	_write_raw(text)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_str(game.campaign.id).is_equal("goblins")
	assert_bool(_saves.restore_into(game)).is_true()
	assert_str(game.campaign.id).is_equal("freeport")
	assert_str(game.run.passage_id).is_equal("stranger_seen")
	assert_int(game.party.size()).is_equal(4)
	var original: Dictionary = JSON.parse_string(text)
	var rewritten: Dictionary = JSON.parse_string(JSON.stringify(SaveManagerScript.snapshot(game)))
	rewritten["saved_at"] = original["saved_at"]
	assert_dict(rewritten).is_equal(original)


## v8 : une campagne absente, vide ou d'un autre type rend la sauvegarde
## illisible ; une campagne disparue du jeu ne se reprend pas.
func test_the_campaign_of_a_v8_save_is_validated() -> void:
	var valid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_1_12_0))
	var missing := valid.duplicate(true)
	missing.erase("campaign")
	for raw: Dictionary in [missing, _with(valid, "campaign", 3), _with(valid, "campaign", "")]:
		_write_raw(JSON.stringify(raw))
		assert_int(_saves.reload()).override_failure_message(str(raw.get("campaign"))).is_equal(
			SaveManagerScript.Status.CORRUPT
		)
	_write_raw(JSON.stringify(_with(valid, "campaign", "dragons")))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_false()
	assert_int(_saves.status).is_equal(SaveManagerScript.Status.CORRUPT)
	# Le passage d'une campagne n'existe pas dans l'autre.
	_write_raw(JSON.stringify(_with(valid, "campaign", "goblins")))
	_saves.reload()
	assert_bool(_saves.restore_into(game)).is_false()


func _with(raw: Dictionary, key: String, value: Variant) -> Dictionary:
	var changed := raw.duplicate(true)
	changed[key] = value
	return changed


## v6 → v7 : l'étape devient le passage de même nom (l'embuscade se joue à
## la fin de l'introduction ; une histoire finie s'arrête sur le dernier
## passage), et le repos en attente reste en attente.
func test_v6_steps_become_passages() -> void:
	var cases := {
		"intro": "intro",
		"goblin_ambush": "intro",
		"after_ambush": "after_ambush",
		"goblin_band": "goblin_band",
		"victory": "victory",
		"": "victory"
	}
	for step: String in cases:
		_write_raw(
			JSON.stringify(
				_valid_save(
					{"version": 6, "story_step": step, "pending_rest": step == "after_ambush", "party": _v6_party()}
				)
			)
		)
		assert_int(_saves.reload()).override_failure_message(step).is_equal(SaveManagerScript.Status.OK)
		assert_str(_story()["passage"]).override_failure_message(step).is_equal(cases[step])
		assert_array(_story()["history"]).is_equal([cases[step]])
		assert_bool(_story()["rest_pending"]).is_equal(step == "after_ambush")
		assert_bool(_story()["long_rest_pending"]).is_false()
		assert_int(_story()["gold"]).is_equal(0)
		assert_array(_story()["handouts"]).is_empty()
		for legacy: String in ["story_step", "party", "pending_rest"]:
			assert_bool(_saves.data.has(legacy)).override_failure_message(legacy).is_false()


func _v6_party() -> Array:
	return [
		{"def_id": "fighter_lvl1", "hp_current": 9, "resources": {"second_wind": 1, "heroic_inspiration": 0}},
		{"def_id": "rogue_lvl1", "hp_current": 10, "resources": {}},
	]


func _v6_step(path: String) -> String:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return raw["story_step"]


func test_snapshot_and_restore_a_game() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	game.new_game()
	game.party[0].hp = 8
	game.party[0].resources[Feature.SECOND_WIND] = 1
	game.party[0].resources[Feature.HEROIC_INSPIRATION] = 0
	_saves.write(SaveManagerScript.snapshot(game))
	_saves.reload()

	var restored: GameStateScript = auto_free(GameStateScript.new())
	restored.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(restored)).is_true()
	assert_str(restored.run.passage_id).is_equal("intro")
	assert_int(restored.party[0].hp).is_equal(8)
	assert_int(restored.party[0].uses_left(Feature.SECOND_WIND)).is_equal(1)
	assert_bool(restored.party[0].uses_left(Feature.HEROIC_INSPIRATION) > 0).is_false()


## Les sauvegardes écrites par la 1.0.0 (format 1), la 1.2.0 (format 2) et
## la 1.4.0 (format 4), au début de l'embuscade : elles se reprennent, avec
## le groupe d'aujourd'hui, frais.
func test_saves_written_by_1_0_0_1_2_0_and_1_4_0_are_restored() -> void:
	for path: String in [SAVE_1_0_0, SAVE_1_2_0, SAVE_1_4_0]:
		_write_raw(FileAccess.get_file_as_string(path))
		assert_int(_saves.reload()).override_failure_message(path).is_equal(SaveManagerScript.Status.OK)
		assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
		var game: GameStateScript = auto_free(GameStateScript.new())
		game.setup(DataRegistry.load_from())
		assert_bool(_saves.restore_into(game)).override_failure_message(path).is_true()
		assert_str(game.run.passage_id).is_equal("intro")
		(
			assert_array(game.party.map(func(member: PartyMember) -> StringName: return member.id))
			. contains_exactly([&"fighter_lvl1", &"rogue_lvl1"])
		)
		var fighter := game.party[0]
		assert_int(fighter.hp).is_equal(12)
		assert_dict(fighter.resources).is_equal({&"second_wind": 2, &"heroic_inspiration": 1})
		assert_int(game.party[1].ammunition[&"shortbow"]).is_equal(20)


func test_version_1_save_is_migrated_with_full_resources() -> void:
	_write_raw(
		(
			JSON
			. stringify(
				{
					"version": 1,
					"saved_at": "2026-11-17T09:30:00Z",
					"story_step": "goblin_ambush",
					"story_completed": false,
					"player": {"def_id": "fighter_lvl1", "hp_current": 9},
				}
			)
		)
	)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
	assert_int(_story()["party"][0]["hp_current"]).is_equal(9)
	assert_dict(_story()["party"][0]["resources"]).is_equal({"second_wind": 2, "heroic_inspiration": 1})


func test_version_2_save_becomes_the_fighter_and_a_fresh_rogue() -> void:
	_write_raw(
		(
			JSON
			. stringify(
				{
					"version": 2,
					"saved_at": "2026-11-17T09:30:00Z",
					"story_step": "goblin_ambush",
					"story_completed": false,
					"player":
					{"def_id": "fighter_lvl1", "hp_current": 7, "second_wind_uses": 1, "heroic_inspiration": false},
				}
			)
		)
	)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
	assert_bool(_saves.data.has("player")).is_false()
	assert_int((_story()["party"] as Array).size()).is_equal(2)
	assert_str(_story()["party"][1]["def_id"]).is_equal("rogue_lvl1")
	assert_str(_story()["party"][0]["def_id"]).is_equal("fighter_lvl1")
	assert_int(_story()["party"][0]["hp_current"]).is_equal(7)
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_int(game.party[0].hp).is_equal(7)


func test_restored_resources_never_exceed_the_character_sheet() -> void:
	_saves.write(
		_valid_save(
			{
				"party":
				[
					{"def_id": "fighter_lvl1", "hp_current": 9, "second_wind_uses": 9, "heroic_inspiration": true},
					{"def_id": "rogue_lvl1", "hp_current": 10, "second_wind_uses": 0, "heroic_inspiration": false}
				]
			}
		)
	)
	_saves.reload()
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_int(game.party[0].uses_left(Feature.SECOND_WIND)).is_equal(2)


func test_save_pointing_to_unknown_step_cannot_be_restored() -> void:
	_saves.write(_valid_save({"story_step": "chapitre_inexistant"}))
	_saves.reload()
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_false()
	assert_int(_saves.status).is_equal(SaveManagerScript.Status.CORRUPT)


func test_nothing_to_restore_without_a_valid_save() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.NONE)
	assert_bool(_saves.restore_into(game)).is_false()
	_write_raw("{ ceci n'est pas du JSON")
	_saves.reload()
	assert_bool(_saves.restore_into(game)).is_false()
	assert_int(_saves.status).is_equal(SaveManagerScript.Status.CORRUPT)


func test_saves_automatically_when_progress_changes() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	_saves.watch(game)
	game.new_game()
	_saves.reload()
	assert_str(_story()["passage"]).is_equal("intro")
	game.complete_combat(GameStateScript.Outcome.VICTORY)
	_saves.reload()
	assert_str(_story()["passage"]).is_equal("after_ambush")
	assert_bool(_story()["rest_pending"]).is_true()


func test_version_3_save_gets_the_rogue_and_the_new_story() -> void:
	_write_raw(
		(
			JSON
			. stringify(
				{
					"version": 3,
					"saved_at": "2026-11-17T09:30:00Z",
					"story_step": "victory",
					"story_completed": false,
					"party":
					[{"def_id": "fighter_lvl1", "hp_current": 5, "second_wind_uses": 0, "heroic_inspiration": false}],
				}
			)
		)
	)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
	# L'ancienne fin, juste après l'embuscade, mène maintenant à la bande.
	assert_str(_story()["passage"]).is_equal("after_ambush")
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_int(game.party[0].hp).is_equal(5)
	assert_str(game.party[1].id).is_equal(&"rogue_lvl1")
	assert_int(game.party[1].hp).is_equal(10)
	assert_int(game.party[1].ammunition[&"shortbow"]).is_equal(20)
	assert_int(game.party[1].hit_dice).is_equal(1)


func test_v4_save_is_migrated_without_a_pending_rest() -> void:
	var v4 := _valid_save({"version": 4, "story_step": "after_ambush"})
	v4.erase("pending_rest")
	_write_raw(JSON.stringify(v4))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_int(_saves.data["version"]).is_equal(SaveManagerScript.CURRENT_VERSION)
	assert_bool(_story()["rest_pending"]).is_false()


func test_pending_rest_is_saved_and_read_back() -> void:
	var save := _valid_save({"version": 5, "story_step": "after_ambush", "pending_rest": true})
	_write_raw(JSON.stringify(save))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_bool(_story()["rest_pending"]).is_true()


func test_invalid_pending_rest_is_corrupt() -> void:
	_write_raw(JSON.stringify(_valid_save({"version": 5, "pending_rest": "oui"})))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.CORRUPT)


func test_known_monsters_are_saved_and_read_back() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	game.new_game()
	game.learn_monster(&"goblin_warrior")
	_saves.write(SaveManagerScript.snapshot(game))
	_saves.reload()
	var restored: GameStateScript = auto_free(GameStateScript.new())
	restored.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(restored)).is_true()
	assert_array(restored.known_monsters).contains_exactly([&"goblin_warrior"])


func test_older_saves_know_no_monster_and_unknown_ids_are_forgotten() -> void:
	_saves.write(_valid_save())
	_saves.reload()
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(game)).is_true()
	assert_array(game.known_monsters).is_empty()
	_saves.write(_valid_save({"known_monsters": ["goblin_minion", "dragon_rouge"]}))
	_saves.reload()
	assert_bool(_saves.restore_into(game)).is_true()
	assert_array(game.known_monsters).contains_exactly([&"goblin_minion"])


## Les dés du récit reprennent là où la sauvegarde les a laissés : recharger
## ne change pas l'issue d'un test. Un état illisible les fait repartir au
## hasard, sans refuser la sauvegarde.
func test_story_dice_resume_from_the_save() -> void:
	var game: GameStateScript = auto_free(GameStateScript.new())
	game.setup(DataRegistry.load_from())
	game.new_game()
	game.story_dice = Dice.seeded(3)
	_saves.write(SaveManagerScript.snapshot(game))
	var expected := game.story_dice.roll_die(20)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	var resumed: GameStateScript = auto_free(GameStateScript.new())
	resumed.setup(DataRegistry.load_from())
	assert_bool(_saves.restore_into(resumed)).is_true()
	assert_int(resumed.story_dice.roll_die(20)).is_equal(expected)
	var save := SaveManagerScript.snapshot(game)
	save["story_dice"] = "beaucoup"
	_saves.write(save)
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.OK)
	assert_bool(_saves.restore_into(resumed)).is_true()
	assert_object(resumed.story_dice).is_null()


func test_invalid_known_monsters_are_corrupt() -> void:
	_write_raw(JSON.stringify(_valid_save({"known_monsters": "goblin_warrior"})))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.CORRUPT)
	_write_raw(JSON.stringify(_valid_save({"known_monsters": [3]})))
	assert_int(_saves.reload()).is_equal(SaveManagerScript.Status.CORRUPT)
