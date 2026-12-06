extends GdUnitTestSuite

var _registry: DataRegistry


# Note gdUnit4 : before() s'exécute une seule fois avant toute la suite.
func before() -> void:
	_registry = DataRegistry.load_from()


func test_real_data_loads_without_errors() -> void:
	assert_array(_registry.errors()).is_empty()


func test_finds_each_definition_by_id() -> void:
	assert_str(_registry.character(&"fighter_lvl1").display_name).is_equal("Guerrier")
	assert_str(_registry.character(&"goblin_warrior").display_name).is_equal("Gobelin guerrier")
	assert_str(_registry.weapon(&"greatsword").display_name).is_equal("Épée à deux mains")
	assert_str(_registry.weapon(&"scimitar").display_name).is_equal("Cimeterre")
	assert_str(_registry.item(&"wand_of_magic_missiles").display_name).is_equal("Baguette de projectiles magiques")
	assert_object(_registry.encounter(&"goblin_ambush")).is_not_null()
	assert_object(_registry.dialogue(&"intro")).is_not_null()
	assert_object(_registry.dialogue(&"victory")).is_not_null()
	assert_object(_registry.story).is_not_null()


func test_unknown_id_returns_null() -> void:
	assert_object(_registry.character(&"dragon")).is_null()
	assert_object(_registry.weapon(&"")).is_null()
	assert_object(_registry.item(&"../characters/fighter_lvl1")).is_null()


func test_weapons_and_magic_items_share_one_table() -> void:
	assert_object(_registry.item(&"dagger")).is_same(_registry.weapon(&"dagger"))
	assert_object(_registry.item(&"wand_of_magic_missiles")).is_instanceof(MagicItemDef)
	# Un objet magique n'est pas une arme.
	assert_object(_registry.weapon(&"wand_of_magic_missiles")).is_null()


## SRD « Unarmed Strike » : Force, 1 + Force dégâts contondants, sans dé.
## Une fiche de contenu à part : le registre ne la connaît pas, on ne la
## ramasse ni ne la range.
func test_unarmed_strike_is_content_outside_the_registry() -> void:
	var unarmed := WeaponDef.unarmed_strike()
	assert_object(unarmed).is_same(WeaponDef.unarmed_strike())
	assert_str(unarmed.id).is_equal(WeaponDef.UNARMED_STRIKE)
	assert_str(unarmed.display_name).is_equal("Mains nues")
	assert_str(unarmed.damage_dice).is_empty()
	assert_int(unarmed.damage_type).is_equal(DamageType.Type.BLUDGEONING)
	assert_int(unarmed.ability).is_equal(Abilities.Ability.STRENGTH)
	assert_int(unarmed.kind).is_equal(WeaponDef.Kind.MELEE)
	assert_object(_registry.item(WeaponDef.UNARMED_STRIKE)).is_null()


func test_default_registry_is_loaded_once() -> void:
	assert_object(DataRegistry.default()).is_same(DataRegistry.default())
	assert_object(DataRegistry.default().item(&"dagger")).is_not_null()


func test_characters_reference_the_shared_weapon_files() -> void:
	# Les armes des fiches sont les mêmes objets que ceux du registre : modifier
	# greatsword.tres suffit à changer l'arme du Guerrier.
	assert_object(_registry.character(&"fighter_lvl1").weapons[0]).is_same(_registry.weapon(&"greatsword"))


func test_reports_badly_named_and_wrongly_typed_files() -> void:
	var bad := DataRegistry.load_from("res://tests/fixtures/bad_data")
	var errors := "\n".join(bad.errors())
	assert_str(errors).contains("wrong_id.tres : id « another_id » différent du nom de fichier « wrong_id »")
	assert_str(errors).contains("not_a_weapon.tres n'est pas un WeaponDef")
	assert_str(errors).contains("Histoire introuvable")
	assert_str(errors).contains("magic_items/twin.tres : id « twin » déjà pris")
	assert_object(bad.character(&"another_id")).is_null()
	assert_object(bad.weapon(&"not_a_weapon")).is_null()
