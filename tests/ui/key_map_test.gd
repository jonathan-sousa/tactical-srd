## Touches du combat (KeyMap) : une touche par geste, pour qu'aucune n'en
## déclenche deux. Exceptions voulues : R, Ramasser quand c'est proposé,
## sinon Interagir ; 7, la capacité de la classe (Second souffle,
## Sorcellerie innée ou Étincelle divine : aucune fiche n'en a deux).
extends GdUnitTestSuite


func test_each_key_has_one_use() -> void:
	var physical: Array[Key] = []
	physical.append_array(KeyMap.WEAPON_KEYS)
	physical.append_array(KeyMap.UNARMED_KEYS)
	physical.append_array(KeyMap.SPELL_KEYS)
	physical.append(KeyMap.KNOCK_OUT_KEY)
	for id: StringName in KeyMap.PHYSICAL_ACTION_KEYS:
		if id != InteractAction.PICK_UP_ID:
			physical.append(KeyMap.PHYSICAL_ACTION_KEYS[id])
	# Celles du reste de l'écran : J (journal), O et N (questions), Espace
	# (Fin de tour), F9 (rapport de bug, partout).
	physical.append_array([KEY_J, KEY_O, KEY_N, KEY_SPACE, QaBridge.REPORT_KEY])
	var logical: Array[Key] = []
	for id: StringName in KeyMap.ACTION_KEYS:
		if id != InnateSorceryAction.ID and id != DivineSparkAction.ID:
			logical.append(KeyMap.ACTION_KEYS[id])
	for key in physical:
		assert_int(physical.count(key)).override_failure_message("Touche %s prise deux fois" % key).is_equal(1)
		assert_bool(logical.has(key)).is_false()
	for key in logical:
		assert_int(logical.count(key)).override_failure_message("Touche %s prise deux fois" % key).is_equal(1)
	assert_int(KeyMap.ACTION_KEYS[InnateSorceryAction.ID]).is_equal(KeyMap.ACTION_KEYS[SecondWindAction.ID])
	assert_int(KeyMap.ACTION_KEYS[DivineSparkAction.ID]).is_equal(KeyMap.ACTION_KEYS[SecondWindAction.ID])
	assert_int(KeyMap.PHYSICAL_ACTION_KEYS[InteractAction.PICK_UP_ID]).is_equal(
		KeyMap.PHYSICAL_ACTION_KEYS[InteractAction.ID]
	)
