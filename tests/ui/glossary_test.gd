## Glossaire : les liens posés dans un texte, et le contenu des fiches.
extends GdUnitTestSuite


func _entry(id: StringName, forms: PackedStringArray, description := "") -> GlossaryEntryDef:
	var entry := GlossaryEntryDef.new()
	entry.id = id
	entry.display_name = str(id)
	entry.forms = forms
	entry.description = description
	return entry


func _glossary() -> Glossary:
	var entries: Array[GlossaryEntryDef] = [
		_entry(&"action", ["action", "actions"]),
		_entry(&"bonus_action", ["action bonus"]),
		_entry(&"advantage", ["avantage"]),
		_entry(&"range", ["portée"]),
		_entry(&"opportunity_attack", ["attaque d'opportunité"]),
		_entry(&"help", ["Aider"]),
		_entry(&"armor_class", ["CA"]),
	]
	return Glossary.new(entries)


func test_a_known_word_becomes_a_link() -> void:
	assert_str(_glossary().link("Attaque avec l'avantage.")).is_equal("Attaque avec l'[url=advantage]avantage[/url].")


func test_every_occurrence_is_linked() -> void:
	assert_str(_glossary().link("avantage ou avantage")).is_equal(
		"[url=advantage]avantage[/url] ou [url=advantage]avantage[/url]"
	)


func test_the_longest_form_wins() -> void:
	assert_str(_glossary().link("une action bonus, puis une action")).is_equal(
		"une [url=bonus_action]action bonus[/url], puis une [url=action]action[/url]"
	)


func test_a_lowercase_form_also_matches_at_the_start_of_a_sentence() -> void:
	assert_str(_glossary().link("Avantage.")).is_equal("[url=advantage]Avantage[/url].")


func test_a_capitalized_form_only_matches_itself() -> void:
	# « Aider » est l'action ; le verbe « aider » reste un mot ordinaire.
	assert_str(_glossary().link("Aider, pour aider")).is_equal("[url=help]Aider[/url], pour aider")


func test_words_inside_other_words_are_left_alone() -> void:
	# « portée » dans « emportée », « CA » dans « CAS » : pas des mots du glossaire.
	assert_str(_glossary().link("emportée, CAS, portées")).is_equal("emportée, CAS, portées")
	assert_str(_glossary().link("portée.")).is_equal("[url=range]portée[/url].")


func test_both_apostrophes_match() -> void:
	assert_str(_glossary().link("attaque d’opportunité")).is_equal(
		"[url=opportunity_attack]attaque d’opportunité[/url]"
	)


func test_existing_bbcode_stays_intact() -> void:
	var text := "[color=#ff0000]avantage[/color] [b]CA[/b] [url=x]action[/url]"
	assert_str(_glossary().link(text)).is_equal(
		"[color=#ff0000][url=advantage]avantage[/url][/color] [b][url=armor_class]CA[/url][/b] [url=x]action[/url]"
	)


func test_an_entry_does_not_link_to_itself() -> void:
	assert_str(_glossary().link("avantage et action", &"advantage")).is_equal("avantage et [url=action]action[/url]")


func test_linked_ids_lists_the_words_of_a_text() -> void:
	assert_array(_glossary().linked_ids("[b]CA[/b] et avantage")).is_equal([&"armor_class", &"advantage"])


# --- Contenu du jeu ----------------------------------------------------------------


func test_every_entry_loads_with_a_name_forms_and_a_description() -> void:
	var registry := DataRegistry.load_from()
	assert_array(registry.errors()).is_empty()
	var entries := registry.glossary_entries()
	assert_int(entries.size()).is_greater_equal(60)
	for entry in entries:
		assert_str(entry.display_name).override_failure_message(str(entry.id)).is_not_empty()
		assert_bool(entry.forms.is_empty()).override_failure_message(str(entry.id)).is_false()
		assert_str(entry.description).override_failure_message(str(entry.id)).is_not_empty()


func test_no_form_belongs_to_two_entries() -> void:
	var owners: Dictionary[String, StringName] = {}
	for entry in DataRegistry.load_from().glossary_entries():
		for form in entry.forms:
			(
				assert_bool(owners.has(form))
				. override_failure_message("« %s » : %s et %s" % [form, owners.get(form, &""), entry.id])
				. is_false()
			)
			owners[form] = entry.id


## Chaque définition renvoie au moins à un autre mot, pour que la cascade ne
## s'arrête pas net ; et chaque fiche est atteinte depuis une autre, ou
## depuis l'interface (ses formes apparaissent dans les textes du jeu).
func test_every_definition_links_to_another_entry() -> void:
	var entries := DataRegistry.load_from().glossary_entries()
	var glossary := Glossary.new(entries)
	for entry in entries:
		var ids := glossary.linked_ids(glossary.link(entry.description, entry.id))
		ids.erase(entry.id)
		assert_bool(ids.is_empty()).override_failure_message("%s ne renvoie à rien" % entry.id).is_false()


## Les conditions et effets décrits par le glossaire : leur fiche existe.
func test_conditions_applied_by_the_game_have_an_entry() -> void:
	var registry := DataRegistry.load_from()
	for id: StringName in EffectTexts.GLOSSARY_IDS.values():
		assert_object(registry.glossary_entry(id)).override_failure_message(str(id)).is_not_null()
