extends GdUnitTestSuite

const Fixtures := preload("res://tests/helpers/fixtures.gd")


func test_starts_with_max_hp() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER, Vector2i(2, 3))
	assert_int(fighter.hp).is_equal(12)
	assert_that(fighter.cell).is_equal(Vector2i(2, 3))
	assert_bool(fighter.is_down()).is_false()
	assert_bool(fighter.reaction_available).is_true()


## Les armes sont les objets qui en sont, dans l'ordre où il les a eus :
## la fiche, puis ce qu'il a trouvé (le choix d'arme de l'IA en dépend).
func test_weapons_are_the_items_that_are_weapons_in_order() -> void:
	var rogue := Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER)
	var wand := Fixtures.wand_of_magic_missiles()
	Inventory.keep_found(rogue, wand, 1)
	Inventory.keep_found(rogue, Fixtures.javelin(), 2)
	var ids: Array[StringName] = []
	for weapon in rogue.weapons():
		ids.append(weapon.id)
	assert_array(ids).contains_exactly([&"shortsword", &"shortbow", &"dagger", &"javelin"])
	assert_array(rogue.items).contains([wand])
	assert_object(rogue.item_by_id(wand.id)).is_same(wand)
	assert_object(rogue.weapon_by_id(wand.id)).is_null()


## SRD « Armor Class » : un monstre a la CA de son bloc ; un personnage,
## celle de son armure, ou 10 + Dextérité sans armure.
func test_armor_class_comes_from_the_armor_or_the_stat_block() -> void:
	assert_int(Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY).armor_class()).is_equal(15)
	assert_int(Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER).armor_class()).is_equal(16)
	assert_int(Combatant.new(Fixtures.rogue_lvl1(), Combatant.Side.PLAYER).armor_class()).is_equal(11 + 3)
	var unarmored := Fixtures.rogue_lvl1()
	unarmored.armor = null
	unarmored.armor_class = 18
	assert_int(Combatant.new(unarmored, Combatant.Side.PLAYER).armor_class()).is_equal(10 + 3)


## Légère : + DEX ; intermédiaire : + DEX, 2 au plus ; lourde : rien.
func test_armor_categories_add_dexterity_differently() -> void:
	var armor := ArmorDef.new()
	armor.base_armor_class = 14
	armor.category = ArmorDef.Category.LIGHT
	assert_int(armor.armor_class_for(3)).is_equal(17)
	assert_int(armor.armor_class_for(-1)).is_equal(13)
	armor.category = ArmorDef.Category.MEDIUM
	assert_int(armor.armor_class_for(3)).is_equal(16)
	assert_int(armor.armor_class_for(-1)).is_equal(13)
	armor.category = ArmorDef.Category.HEAVY
	assert_int(armor.armor_class_for(3)).is_equal(14)
	assert_int(armor.armor_class_for(-1)).is_equal(14)


func test_attack_bonus_is_ability_modifier_plus_proficiency() -> void:
	var fighter := Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER)
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	# Brief : Épée à deux mains +5 (FOR 17), Cimeterre +4 (DEX 15).
	assert_int(fighter.attack_bonus(Fixtures.greatsword())).is_equal(5)
	assert_int(goblin.attack_bonus(Fixtures.scimitar())).is_equal(4)


func test_damage_modifier_is_ability_modifier() -> void:
	(
		assert_int(Combatant.new(Fixtures.bare_fighter(), Combatant.Side.PLAYER).damage_modifier(Fixtures.greatsword()))
		. is_equal(3)
	)
	(
		assert_int(Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY).damage_modifier(Fixtures.scimitar()))
		. is_equal(2)
	)


func test_take_damage_reduces_hp() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	assert_int(goblin.take_damage(4)).is_equal(4)
	assert_int(goblin.hp).is_equal(6)
	assert_bool(goblin.is_down()).is_false()


func test_take_damage_stops_at_zero() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	# 15 dégâts sur 10 PV : seuls 10 PV sont réellement perdus.
	assert_int(goblin.take_damage(15)).is_equal(10)
	assert_int(goblin.hp).is_equal(0)
	assert_bool(goblin.is_down()).is_true()


func test_two_combatants_do_not_share_state() -> void:
	var definition := Fixtures.bare_goblin()
	var first := Combatant.new(definition, Combatant.Side.ENEMY)
	var second := Combatant.new(definition, Combatant.Side.ENEMY)
	first.take_damage(5)
	assert_int(second.hp).is_equal(10)
	assert_int(definition.max_hp).is_equal(10)


func test_the_dead_regain_nothing() -> void:
	var goblin := Combatant.new(Fixtures.bare_goblin(), Combatant.Side.ENEMY)
	goblin.take_damage(10)
	goblin.dead = true
	assert_int(goblin.heal(5)).is_equal(0)
	assert_int(goblin.hp).is_equal(0)
