## Compatibilité des enregistrements de combat avec les versions publiées :
## des fichiers écrits par la 1.7.1 et la 1.7.3 (tests/fixtures/records, voir son
## README) doivent se relire et se réécrire à l'identique, et un combat
## enregistré doit se rejouer jusqu'au même résultat. L'aller-retour de
## combat_record_test ne suffit pas : un champ renommé des deux côtés le
## passerait, et casserait les fichiers des joueurs.
extends GdUnitTestSuite

const RecordedGames := preload("res://tests/helpers/recorded_games.gd")
const RECORDS_DIR := "res://tests/fixtures/records"
const RULES_DIR := "res://rules"


## La situation dans laquelle la 1.7.1 a écrit les entrées : le combat du
## groupe (Guerrier et Roublard), graine 42.
func _reference_state() -> CombatState:
	var registry := DataRegistry.load_from()
	var definitions: Array[CharacterDef] = [registry.character(&"fighter_lvl1"), registry.character(&"rogue_lvl1")]
	var state := CombatState.create_party(registry.encounter(&"goblin_band"), definitions)
	state.start(Dice.seeded(42))
	return state


func _read(file_name: String) -> String:
	return FileAccess.get_file_as_string(RECORDS_DIR.path_join(file_name))


func _actor_at(state: CombatState, cell: Array) -> Combatant:
	var wanted := Vector2i(int(cell[0]), int(cell[1]))
	for combatant in state.combatants:
		if combatant.cell == wanted:
			return combatant
	return null


## Nombres relus du JSON : des flottants des deux côtés, pour comparer.
func _as_json(entry: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(entry))


func test_entries_written_by_1_7_1_read_and_write_back_identically() -> void:
	var state := _reference_state()
	var cases: Array = JSON.parse_string(_read("entries-1.7.1.json"))
	assert_int(cases.size()).is_equal(41)
	var types: Dictionary[String, bool] = {}
	for case: Dictionary in cases:
		var entry: Dictionary = case["entry"]
		types[str(entry["type"])] = true
		var actor := _actor_at(state, case["actor_cell"])
		assert_object(actor).override_failure_message("Personne en %s" % [case["actor_cell"]]).is_not_null()
		var action := CombatRecord.action_from_dict(state, actor, entry)
		assert_object(action).override_failure_message("Illisible : %s" % [entry]).is_not_null()
		if action == null:
			continue
		assert_dict(_as_json(action.to_dict())).is_equal(entry)
	# Toutes les sortes de choix de la 1.7.1 sont couvertes.
	assert_int(types.size()).is_equal(31)


func test_a_combat_recorded_by_1_7_1_replays_to_the_same_outcome() -> void:
	_assert_replays_to_the_same_outcome(CombatRecord.from_json(_read("goblin_ambush-42-1.7.1.json")))


## Le groupe de la 1.7.3 porte ce que la 1.7.1 n'avait pas : la baguette et
## ses charges, des flèches tirées.
func test_a_party_combat_recorded_by_1_7_3_replays_to_the_same_outcome() -> void:
	var recorded := CombatRecord.from_json(_read("goblin_band-42-1.7.3.json"))
	assert_object(recorded).is_not_null()
	if recorded == null:
		return
	var rogue := recorded.party[1]
	assert_int(rogue.extra_items[&"wand_of_magic_missiles"]).is_equal(1)
	assert_int(rogue.item_charges[&"wand_of_magic_missiles"]).is_equal(7)
	assert_int(rogue.ammunition[&"shortbow"]).is_equal(19)
	_assert_replays_to_the_same_outcome(recorded)


## Le même combat au format v7, écrit par cette version : il se rejoue, et
## se réécrit à l'identique.
func test_a_party_combat_recorded_by_1_8_0_replays_and_writes_back_identically() -> void:
	var text := _read("goblin_band-42-1.8.0.json")
	var recorded := CombatRecord.from_json(text)
	assert_object(recorded).is_not_null()
	if recorded == null:
		return
	assert_dict(JSON.parse_string(recorded.to_json())).is_equal(JSON.parse_string(text))
	assert_int(recorded.party[1].extra_items[&"wand_of_magic_missiles"]).is_equal(1)
	_assert_replays_to_the_same_outcome(recorded)


func _assert_replays_to_the_same_outcome(recorded: CombatRecord) -> void:
	assert_object(recorded).is_not_null()
	if recorded == null:
		return
	assert_array(recorded.entries).is_not_empty()
	var replayed := RecordedGames.replay(recorded)
	assert_object(replayed).override_failure_message("Le rejeu a divergé").is_not_null()
	if replayed != null:
		assert_dict(CombatRecord.outcome_of(replayed)).is_equal(recorded.outcome)


func test_every_recordable_action_has_a_reader() -> void:
	# Le RECORD déclaré par chaque script de rules/, sous-dossiers compris.
	var declared: Dictionary[String, String] = {}
	# La table des lecteurs est privée : le jeu ne s'en sert qu'à travers
	# action_from_dict, le test la lit directement.
	var readable := CombatRecord._decoders().keys()
	for path in _scripts(RULES_DIR):
		var constants := (load(path) as Script).get_script_constant_map()
		if not constants.has("RECORD"):
			continue
		var type: String = constants["RECORD"]
		if declared.has(type):
			fail("RECORD « %s » déclaré deux fois : %s et %s" % [type, declared[type], path])
		declared[type] = path
		if not readable.has(type):
			fail("%s déclare RECORD « %s » mais CombatRecord ne sait pas le lire." % [path, type])
		# Nomenclature : une action proposée au joueur a aussi son ID.
		if typeof(constants.get("ID")) != TYPE_STRING_NAME:
			fail("%s déclare RECORD mais pas d'ID (StringName)." % path)
	# Et la table ne lit rien que personne ne déclare.
	for type: String in readable:
		if not declared.has(type):
			fail("CombatRecord lit « %s », qu'aucune action ne déclare." % type)
	assert_int(declared.size()).is_equal(31)


func _scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	for sub_dir in DirAccess.get_directories_at(dir_path):
		found.append_array(_scripts(dir_path.path_join(sub_dir)))
	return found
