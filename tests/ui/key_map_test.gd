## Touches du combat (KeyMap) : une touche par geste, pour qu'aucune n'en
## déclenche deux. Seule exception voulue : R, Ramasser quand c'est proposé,
## sinon Interagir.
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
	# (Fin de tour).
	physical.append_array([KEY_J, KEY_O, KEY_N, KEY_SPACE])
	var logical: Array[Key] = KeyMap.ACTION_KEYS.values()
	for key in physical:
		assert_int(physical.count(key)).override_failure_message("Touche %s prise deux fois" % key).is_equal(1)
		assert_bool(logical.has(key)).is_false()
	for key in logical:
		assert_int(logical.count(key)).override_failure_message("Touche %s prise deux fois" % key).is_equal(1)
	assert_int(KeyMap.PHYSICAL_ACTION_KEYS[InteractAction.PICK_UP_ID]).is_equal(
		KeyMap.PHYSICAL_ACTION_KEYS[InteractAction.ID]
	)
