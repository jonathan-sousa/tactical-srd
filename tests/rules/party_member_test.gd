## Personnage du groupe gardé entre deux combats (PartyMember) : lecture
## d'un fichier (sauvegarde, enregistrement) champ par champ, écriture,
## mise au format courant d'un ancien personnage, objet reçu dans l'histoire.
extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")

## Personnage enregistré (PartyMember.from_dict) : un seul champ faux à la
## fois, sur une fiche de Roublard valide.
const BAD_MEMBER_FIELDS: Array[Dictionary] = [
	{"hit_dice": 1.5},
	{"hit_dice": -2},
	{"hit_dice": "1"},
	{"lethal": 1},
	{"ammunition": []},
	{"ammunition": {"shortbow": -1}},
	{"ammunition": {"shortbow": "20"}},
	{"ammunition": {1: 20}},
	{"resources": []},
	{"resources": {"second_wind": -1}},
	{"resources": {"second_wind": 1.5}},
	{"resources": {"second_wind": "1"}},
	{"resources": {"second_wind": null}},
	{"resources": {1: 1}},
	{"extra_items": "dagger"},
	{"item_charges": []},
	{"item_charges": {"no_such_item": 3}},
	{"item_charges": {"wand_of_magic_missiles": -1}},
	{"item_charges": {"wand_of_magic_missiles": 2.5}},
	{"shield": 1},
	{"shield": "no_such_shield"},
	{"shield": "dagger"},
]


func test_a_saved_member_with_one_bad_field_is_rejected() -> void:
	var good := PartyMember.fresh(Fixtures.rogue_lvl1()).to_dict()
	good["item_charges"] = {"wand_of_magic_missiles": 0}
	assert_object(PartyMember.from_dict(good)).is_not_null()
	for bad: Dictionary in BAD_MEMBER_FIELDS:
		var member := good.duplicate(true)
		member.merge(bad, true)
		var message := "Accepté : %s" % [bad]
		assert_object(PartyMember.from_dict(member)).override_failure_message(message).is_null()
	var without_resources := good.duplicate(true)
	without_resources.erase("resources")
	assert_object(PartyMember.from_dict(without_resources)).is_null()


## Un fichier modifié à la main ne donne pas plus que ce que le jeu permet :
## les charges d'un objet magique bornées aux siennes, pas de charges pour un
## objet qui n'en a pas, un seul exemplaire d'un objet qui ne se lance pas,
## et un nombre raisonnable d'armes de jet trouvées.
func test_a_saved_member_keeps_no_more_items_and_charges_than_possible() -> void:
	var raw := PartyMember.fresh(Fixtures.fighter_lvl1()).to_dict()
	raw["extra_items"] = {"wand_of_magic_missiles": 3, "dagger": 500}
	raw["item_charges"] = {"wand_of_magic_missiles": 9999, "javelin": 999}
	var member := PartyMember.from_dict(raw)
	assert_object(member).is_not_null()
	member.clamp_to(Fixtures.fighter_lvl1())
	assert_dict(member.item_charges).is_equal({&"wand_of_magic_missiles": 7})
	assert_int(member.extra_items[&"wand_of_magic_missiles"]).is_equal(1)
	assert_int(member.extra_items[&"dagger"]).is_equal(PartyMember.MAX_FOUND_ITEMS)


## Des munitions notées pour une arme qui n'en a pas (une dague trouvée) ne
## font pas planter la reprise.
func test_ammunition_for_a_weapon_without_any_is_ignored() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.extra_items[&"dagger"] = 3
	member.ammunition[&"dagger"] = 1
	var fighter := Combatant.new(Fixtures.fighter_lvl1(), Combatant.Side.PLAYER)
	await assert_error(func() -> void: member.apply_to(fighter)).is_success()
	assert_int(fighter.quantity_of(&"dagger")).is_equal(3)


func test_a_member_is_written_with_its_resources_by_feature() -> void:
	var member := PartyMember.fresh(Fixtures.fighter_lvl1())
	member.resources[Feature.SECOND_WIND] = 1
	member.extra_items[&"dagger"] = 1
	var written: Dictionary = JSON.parse_string(JSON.stringify(member.to_dict()))
	assert_dict(written["resources"]).is_equal({"second_wind": 1.0, "heroic_inspiration": 1.0})
	assert_dict(written["extra_items"]).is_equal({"dagger": 1.0})
	for legacy: String in ["second_wind_uses", "heroic_inspiration", "extra_weapons"]:
		assert_bool(written.has(legacy)).override_failure_message(legacy).is_false()
	var read := PartyMember.from_dict(written)
	assert_dict(read.resources).is_equal({Feature.SECOND_WIND: 1, Feature.HEROIC_INSPIRATION: 1})
	assert_dict(read.extra_items).is_equal({&"dagger": 1})


## Personnage d'avant la sauvegarde v6 et l'enregistrement v7 : ses
## capacités sous leurs anciennes clés, ses objets sous `extra_items`.
func test_a_legacy_member_is_upgraded_to_resources_and_extra_items() -> void:
	var legacy := {
		"def_id": "rogue_lvl1",
		"hp_current": 10.0,
		"second_wind_uses": 2.0,
		"heroic_inspiration": true,
		"extra_weapons": {"wand_of_magic_missiles": 1.0},
	}
	var upgraded: Dictionary = PartyMember.upgrade_legacy(legacy)
	assert_dict(upgraded["resources"]).is_equal({"second_wind": 2.0, "heroic_inspiration": 1})
	assert_dict(upgraded["extra_items"]).is_equal({"wand_of_magic_missiles": 1.0})
	for legacy_key: String in ["second_wind_uses", "heroic_inspiration", "extra_weapons"]:
		assert_bool(upgraded.has(legacy_key)).override_failure_message(legacy_key).is_false()
	# Fonction pure : l'original n'est pas touché.
	assert_bool(legacy.has("resources")).is_false()
	assert_object(PartyMember.from_dict(upgraded)).is_not_null()
	# L'Inspiration héroïque dépensée vaut 0.
	legacy["heroic_inspiration"] = false
	assert_int(PartyMember.upgrade_legacy(legacy)["resources"]["heroic_inspiration"]).is_equal(0)


func test_an_upgraded_member_with_a_missing_or_bad_value_is_still_rejected() -> void:
	var good := {"def_id": "fighter_lvl1", "hp_current": 12, "second_wind_uses": 2, "heroic_inspiration": true}
	var bad_values: Array[Dictionary] = [
		{"second_wind_uses": -1},
		{"second_wind_uses": 1.5},
		{"second_wind_uses": "2"},
		{"heroic_inspiration": "oui"},
		{"extra_weapons": "dagger"},
	]
	for bad in bad_values:
		var legacy := good.duplicate()
		legacy.merge(bad, true)
		var message := "Accepté : %s" % [bad]
		var read := PartyMember.from_dict(PartyMember.upgrade_legacy(legacy))
		assert_object(read).override_failure_message(message).is_null()
	for missing: String in ["second_wind_uses", "heroic_inspiration"]:
		var legacy := good.duplicate()
		legacy.erase(missing)
		var read := PartyMember.from_dict(PartyMember.upgrade_legacy(legacy))
		assert_object(read).override_failure_message("Accepté sans %s" % missing).is_null()


func test_a_member_already_upgraded_or_not_a_dictionary_passes_unchanged() -> void:
	var current := PartyMember.fresh(Fixtures.rogue_lvl1()).to_dict()
	assert_dict(PartyMember.upgrade_legacy(current)).is_equal(current)
	assert_str(PartyMember.upgrade_legacy("voleur")).is_equal("voleur")


func test_a_member_receives_a_found_item_once_with_all_its_charges() -> void:
	var member := PartyMember.fresh(Fixtures.rogue_lvl1())
	var wand := Fixtures.wand_of_magic_missiles()
	member.receive(wand)
	member.item_charges[wand.id] = 2
	member.receive(wand)
	member.receive(Fixtures.dagger())
	assert_dict(member.extra_items).is_equal({wand.id: 1, &"dagger": 1})
	assert_dict(member.item_charges).is_equal({wand.id: 2})


## Un bouclier trouvé (le bouclier +1 du trésor de la secte) remplace celui
## de la fiche : il compte dans la CA, se garde d'un combat à l'autre et
## s'écrit dans le fichier ; sans bouclier trouvé, le fichier ne change pas.
func test_a_found_shield_replaces_the_sheet_shield() -> void:
	var thorgrim := Fixtures.thorgrim_lvl1()
	var member := PartyMember.fresh(thorgrim)
	assert_bool(member.to_dict().has("shield")).is_false()
	member.shield = &"shield_plus_one"
	var read := PartyMember.from_dict(member.to_dict())
	assert_str(read.shield).is_equal("shield_plus_one")
	var plain := Combatant.new(thorgrim, Combatant.Side.PLAYER)
	var combatant := Combatant.new(thorgrim, Combatant.Side.PLAYER)
	read.apply_to(combatant)
	assert_int(combatant.armor_class()).is_equal(plain.armor_class() + 1)
	assert_int(combatant.hand_count()).is_equal(plain.hand_count())
	assert_str(PartyMember.of(combatant).shield).is_equal("shield_plus_one")
	assert_str(PartyMember.of(plain).shield).is_empty()
