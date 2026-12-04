## Valeurs des fiches, vérifiées contre le SRD 5.2.1 et le tableau du brief.
extends GdUnitTestSuite

var _registry: DataRegistry


func before() -> void:
	_registry = DataRegistry.load_from()


func test_fighter_matches_srd() -> void:
	var fighter := _registry.character(&"fighter_lvl1")
	# Tableau standard (15, 14, 13, 12, 10, 8) + Soldat : +2 FOR, +1 CON.
	assert_array([fighter.strength, fighter.dexterity, fighter.constitution]).contains_exactly(17, 13, 15)
	assert_array([fighter.intelligence, fighter.wisdom, fighter.charisma]).contains_exactly(8, 12, 10)
	# Niveau 1 : 10 + modificateur de CON.
	assert_int(fighter.max_hp).is_equal(10 + Abilities.modifier(fighter.constitution))
	assert_int(fighter.max_hp).is_equal(12)
	# Cotte de mailles : CA 16, désavantage en Discrétion. Dé de vie : d10.
	assert_str(fighter.armor.id).is_equal("chain_mail")
	assert_int(Combatant.new(fighter, Combatant.Side.PLAYER).armor_class()).is_equal(16)
	assert_bool(fighter.armor.stealth_disadvantage).is_true()
	assert_int(fighter.hit_die).is_equal(10)
	assert_int(fighter.initiative_bonus).is_equal(Abilities.modifier(fighter.dexterity))
	assert_int(fighter.speed_feet).is_equal(30)
	assert_int(fighter.proficiency_bonus).is_equal(2)


func test_fighter_has_every_level_1_feature() -> void:
	var fighter := _registry.character(&"fighter_lvl1")
	assert_str(fighter.species).is_equal("Humain")
	assert_str(fighter.background).is_equal("Soldat")
	assert_int(fighter.level).is_equal(1)
	# Fighting Style, Second Wind (2 utilisations), Weapon Mastery (3 armes).
	assert_bool(fighter.has_feature(Feature.GREAT_WEAPON_FIGHTING)).is_true()
	assert_int(fighter.feature(Feature.SECOND_WIND).uses).is_equal(2)
	assert_array(fighter.weapon_masteries).contains_exactly_in_any_order([&"greatsword", &"flail", &"javelin"])
	# Soldat : Savage Attacker. Humain : Inspiration héroïque (Resourceful),
	# une compétence (Skillful : Médecine) et un don d'origine (Versatile :
	# Skilled, trois compétences).
	(
		assert_array(_feature_ids(fighter))
		. contains_exactly(
			[
				Feature.GREAT_WEAPON_FIGHTING,
				Feature.SAVAGE_ATTACKER,
				Feature.SKILLED,
				Feature.SECOND_WIND,
				Feature.HEROIC_INSPIRATION,
			]
		)
	)
	# Compétences : Athlétisme (Soldat), Perception (Guerrier), Médecine
	# (Skillful), Discrétion, Acrobaties et Intuition (Skilled).
	assert_int(fighter.skill_bonus(CharacterDef.ATHLETICS)).is_equal(5)
	assert_int(fighter.skill_bonus(CharacterDef.PERCEPTION)).is_equal(3)
	assert_int(fighter.skill_bonus(CharacterDef.MEDICINE)).is_equal(3)
	assert_int(fighter.skill_bonus(CharacterDef.STEALTH)).is_equal(3)
	assert_int(fighter.skill_bonus(CharacterDef.ACROBATICS)).is_equal(3)
	assert_int(fighter.skill_bonus(CharacterDef.INSIGHT)).is_equal(3)
	# Équipement de départ A : épée à deux mains, fléau, 8 javelots.
	var weapon_ids: Array[StringName] = []
	for weapon in fighter.weapons:
		weapon_ids.append(weapon.id)
	assert_array(weapon_ids).contains_exactly([&"greatsword", &"flail", &"javelin"])
	assert_int(fighter.weapon_quantities[&"javelin"]).is_equal(8)


func test_goblin_matches_srd() -> void:
	var goblin := _registry.character(&"goblin_warrior")
	assert_array([goblin.strength, goblin.dexterity, goblin.constitution]).contains_exactly(8, 15, 10)
	assert_array([goblin.intelligence, goblin.wisdom, goblin.charisma]).contains_exactly(10, 8, 8)
	# HP 10 (3d6) : on prend la valeur fixe du bloc de statistiques.
	assert_int(goblin.max_hp).is_equal(10)
	assert_int(goblin.armor_class).is_equal(15)
	assert_int(goblin.initiative_bonus).is_equal(2)
	assert_int(goblin.speed_feet).is_equal(30)
	assert_int(goblin.proficiency_bonus).is_equal(2)


func test_goblin_has_its_full_stat_block() -> void:
	var goblin := _registry.character(&"goblin_warrior")
	var weapon_ids: Array[StringName] = []
	for weapon in goblin.weapons:
		weapon_ids.append(weapon.id)
	assert_array(weapon_ids).contains_exactly([&"scimitar", &"shortbow"])
	# Discrétion +6, Perception passive 9 (10 + SAG − 1).
	assert_int(goblin.skill_bonus(CharacterDef.STEALTH)).is_equal(6)
	assert_int(10 + goblin.skill_bonus(CharacterDef.PERCEPTION)).is_equal(9)
	assert_array(_feature_ids(goblin)).contains_exactly([Feature.NIMBLE_ESCAPE, Feature.ADVANTAGE_DAMAGE])
	assert_str((goblin.feature(Feature.ADVANTAGE_DAMAGE) as AdvantageDamageFeature).dice).is_equal("1d4")
	assert_bool(goblin.is_monster).is_true()
	# Les monstres n'ont pas de maîtrise d'arme.
	assert_array(goblin.weapon_masteries).is_empty()


func test_goblin_minion_matches_srd() -> void:
	var minion := _registry.character(&"goblin_minion")
	assert_array([minion.strength, minion.dexterity, minion.constitution]).contains_exactly(8, 15, 10)
	assert_array([minion.intelligence, minion.wisdom, minion.charisma]).contains_exactly(10, 8, 8)
	# HP 7 (2d6) : la valeur fixe du bloc de statistiques.
	assert_int(minion.max_hp).is_equal(7)
	assert_int(minion.armor_class).is_equal(12)
	assert_int(minion.initiative_bonus).is_equal(2)
	assert_int(minion.speed_feet).is_equal(30)
	# Équipement : 3 dagues, qui se lancent.
	assert_array(minion.weapons).has_size(1)
	assert_str(minion.weapons[0].id).is_equal(&"dagger")
	assert_int(minion.weapon_quantities[&"dagger"]).is_equal(3)
	assert_int(minion.skill_bonus(CharacterDef.STEALTH)).is_equal(6)
	assert_int(10 + minion.skill_bonus(CharacterDef.PERCEPTION)).is_equal(9)
	# Pas de dé de dégâts en plus avec l'avantage, contrairement au guerrier.
	assert_array(_feature_ids(minion)).contains_exactly([Feature.NIMBLE_ESCAPE])
	assert_bool(minion.is_monster).is_true()
	assert_array(minion.weapon_masteries).is_empty()


func test_rogue_matches_srd() -> void:
	var rogue := _registry.character(&"rogue_lvl1")
	# Tableau standard + Criminel : +2 DEX, +1 CON (INT reste à 12).
	assert_array([rogue.strength, rogue.dexterity, rogue.constitution]).contains_exactly(8, 17, 15)
	assert_array([rogue.intelligence, rogue.wisdom, rogue.charisma]).contains_exactly(12, 13, 10)
	assert_str(rogue.species).is_equal("Halfelin")
	assert_str(rogue.background).is_equal("Criminel")
	assert_int(rogue.size).is_equal(CharacterDef.Size.SMALL)
	# Niveau 1 : 8 + modificateur de CON. Cuir : 11 + DEX.
	assert_int(rogue.max_hp).is_equal(8 + Abilities.modifier(rogue.constitution))
	assert_str(rogue.armor.id).is_equal("leather_armor")
	assert_int(Combatant.new(rogue, Combatant.Side.PLAYER).armor_class()).is_equal(
		11 + Abilities.modifier(rogue.dexterity)
	)
	assert_int(Combatant.new(rogue, Combatant.Side.PLAYER).armor_class()).is_equal(14)
	# Alert : DEX + bonus de maîtrise à l'initiative.
	assert_int(rogue.initiative_bonus).is_equal(Abilities.modifier(rogue.dexterity) + rogue.proficiency_bonus)
	assert_array(_feature_ids(rogue)).contains_exactly(
		[Feature.ALERT, Feature.HALFLING_LUCK, Feature.NATURALLY_STEALTHY, Feature.SNEAK_ATTACK]
	)
	assert_str((rogue.feature(Feature.SNEAK_ATTACK) as SneakAttackFeature).dice).is_equal("1d6")
	# Armure de cuir : pas de gêne. Dé de vie du Roublard : d8.
	assert_bool(rogue.armor.stealth_disadvantage).is_false()
	assert_int(rogue.hit_die).is_equal(8)
	# Expertise en Discrétion et Perception : maîtrise doublée.
	assert_int(rogue.skill_bonus(CharacterDef.STEALTH)).is_equal(
		Abilities.modifier(rogue.dexterity) + 2 * rogue.proficiency_bonus
	)
	assert_int(rogue.skill_bonus(CharacterDef.PERCEPTION)).is_equal(
		Abilities.modifier(rogue.wisdom) + 2 * rogue.proficiency_bonus
	)
	# Équipement A : épée courte, arc court et 20 flèches, 2 dagues.
	var weapon_ids: Array[StringName] = []
	for weapon in rogue.weapons:
		weapon_ids.append(weapon.id)
	assert_array(weapon_ids).contains_exactly([&"shortsword", &"shortbow", &"dagger"])
	assert_int(rogue.weapon_quantities[&"shortbow"]).is_equal(20)
	assert_int(rogue.weapon_quantities[&"dagger"]).is_equal(2)
	assert_array(rogue.weapon_masteries).contains_exactly_in_any_order([&"shortsword", &"shortbow"])
	assert_bool(rogue.is_monster).is_false()
	assert_bool(rogue.has_feature(Feature.SECOND_WIND)).is_false()
	assert_bool(rogue.has_feature(Feature.HEROIC_INSPIRATION)).is_false()
	var shortsword := _registry.weapon(&"shortsword")
	assert_str(shortsword.damage_dice).is_equal("1d6")
	assert_int(shortsword.damage_type).is_equal(DamageType.Type.PIERCING)
	assert_array(shortsword.properties).contains_exactly_in_any_order([WeaponDef.FINESSE, WeaponDef.LIGHT])
	assert_str(shortsword.mastery).is_equal(WeaponDef.VEX)


## SRD « Armor » : Cotte de mailles (lourde, CA 16, FOR 13, désavantage en
## Discrétion) ; Armure de cuir (légère, 11 + modificateur de DEX).
func test_armor_matches_srd() -> void:
	var chain_mail := load("res://data/armor/chain_mail.tres") as ArmorDef
	assert_int(chain_mail.category).is_equal(ArmorDef.Category.HEAVY)
	assert_int(chain_mail.base_armor_class).is_equal(16)
	assert_int(chain_mail.strength_required).is_equal(13)
	assert_bool(chain_mail.stealth_disadvantage).is_true()
	var leather := load("res://data/armor/leather_armor.tres") as ArmorDef
	assert_int(leather.category).is_equal(ArmorDef.Category.LIGHT)
	assert_int(leather.base_armor_class).is_equal(11)
	assert_int(leather.strength_required).is_equal(0)
	assert_bool(leather.stealth_disadvantage).is_false()


## Le jeu n'applique pas la perte de vitesse sous la Force d'une armure
## (docs/rules-deviations.md) : aucune fiche ne doit en avoir besoin. Une
## fiche sans armure est un monstre, avec la CA de son bloc.
func test_every_character_can_wear_its_armor() -> void:
	for file in ResourceLoader.list_directory("res://data/characters"):
		var definition := load("res://data/characters".path_join(file)) as CharacterDef
		if definition.armor == null:
			assert_bool(definition.is_monster).override_failure_message("%s sans armure" % file).is_true()
			continue
		var message := "%s : Force sous celle de son armure" % file
		assert_int(definition.strength).override_failure_message(message).is_greater_equal(
			definition.armor.strength_required
		)


func test_goblins_are_small() -> void:
	assert_int(_registry.character(&"goblin_warrior").size).is_equal(CharacterDef.Size.SMALL)
	assert_int(_registry.character(&"goblin_minion").size).is_equal(CharacterDef.Size.SMALL)
	assert_int(_registry.character(&"fighter_lvl1").size).is_equal(CharacterDef.Size.MEDIUM)


func test_fighter_is_proficient_in_perception() -> void:
	var fighter := _registry.character(&"fighter_lvl1")
	# SAG + 1, maîtrise + 2 (compétence choisie au niveau 1 de Guerrier).
	assert_int(fighter.skill_bonus(CharacterDef.PERCEPTION)).is_equal(3)
	assert_bool(fighter.is_monster).is_false()


func test_weapons_match_srd() -> void:
	var greatsword := _registry.weapon(&"greatsword")
	assert_str(greatsword.damage_dice).is_equal("2d6")
	assert_int(greatsword.damage_type).is_equal(DamageType.Type.SLASHING)
	assert_int(greatsword.ability).is_equal(Abilities.Ability.STRENGTH)
	assert_int(greatsword.reach_feet).is_equal(5)
	assert_array(greatsword.properties).contains_exactly_in_any_order([WeaponDef.HEAVY, WeaponDef.TWO_HANDED])
	assert_str(greatsword.mastery).is_equal(WeaponDef.GRAZE)

	var flail := _registry.weapon(&"flail")
	assert_str(flail.damage_dice).is_equal("1d8")
	assert_int(flail.damage_type).is_equal(DamageType.Type.BLUDGEONING)
	assert_str(flail.mastery).is_equal(WeaponDef.SAP)

	var javelin := _registry.weapon(&"javelin")
	assert_str(javelin.damage_dice).is_equal("1d6")
	assert_int(javelin.damage_type).is_equal(DamageType.Type.PIERCING)
	assert_int(javelin.kind).is_equal(WeaponDef.Kind.MELEE)
	assert_array(javelin.properties).contains_exactly([WeaponDef.THROWN])
	assert_int(javelin.range_normal_feet).is_equal(30)
	assert_int(javelin.range_long_feet).is_equal(120)
	assert_str(javelin.mastery).is_equal(WeaponDef.SLOW)

	var shortbow := _registry.weapon(&"shortbow")
	assert_int(shortbow.kind).is_equal(WeaponDef.Kind.RANGED)
	assert_str(shortbow.damage_dice).is_equal("1d6")
	assert_int(shortbow.damage_type).is_equal(DamageType.Type.PIERCING)
	assert_int(shortbow.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_int(shortbow.range_normal_feet).is_equal(80)
	assert_int(shortbow.range_long_feet).is_equal(320)
	assert_array(shortbow.properties).contains_exactly_in_any_order([WeaponDef.AMMUNITION, WeaponDef.TWO_HANDED])
	assert_str(shortbow.mastery).is_equal(WeaponDef.VEX)

	var scimitar := _registry.weapon(&"scimitar")
	assert_str(scimitar.damage_dice).is_equal("1d6")
	assert_int(scimitar.damage_type).is_equal(DamageType.Type.SLASHING)
	# Finesse : le Gobelin utilise sa DEX (+4 au bloc de statistiques).
	assert_int(scimitar.ability).is_equal(Abilities.Ability.DEXTERITY)

	var dagger := _registry.weapon(&"dagger")
	assert_str(dagger.damage_dice).is_equal("1d4")
	assert_int(dagger.damage_type).is_equal(DamageType.Type.PIERCING)
	assert_int(dagger.kind).is_equal(WeaponDef.Kind.MELEE)
	assert_int(dagger.ability).is_equal(Abilities.Ability.DEXTERITY)
	assert_array(dagger.properties).contains_exactly_in_any_order(
		[WeaponDef.FINESSE, WeaponDef.LIGHT, WeaponDef.THROWN]
	)
	assert_int(dagger.range_normal_feet).is_equal(20)
	assert_int(dagger.range_long_feet).is_equal(60)
	assert_str(dagger.mastery).is_equal(WeaponDef.NICK)


func test_attack_bonuses_match_stat_blocks() -> void:
	var fighter := Combatant.new(_registry.character(&"fighter_lvl1"), Combatant.Side.PLAYER)
	var goblin := Combatant.new(_registry.character(&"goblin_warrior"), Combatant.Side.ENEMY)
	# Épée à deux mains +5, 2d6+3 ; Cimeterre +4, 1d6+2.
	assert_int(fighter.attack_bonus(fighter.definition.weapons[0])).is_equal(5)
	assert_int(fighter.damage_modifier(fighter.definition.weapons[0])).is_equal(3)
	assert_int(goblin.attack_bonus(goblin.definition.weapons[0])).is_equal(4)
	assert_int(goblin.damage_modifier(goblin.definition.weapons[0])).is_equal(2)
	# Arc court +4, 1d6+2.
	assert_int(goblin.attack_bonus(goblin.definition.weapons[1])).is_equal(4)
	assert_int(goblin.damage_modifier(goblin.definition.weapons[1])).is_equal(2)
	# Sbire : dague +4, 1d4+2.
	var minion := Combatant.new(_registry.character(&"goblin_minion"), Combatant.Side.ENEMY)
	assert_int(minion.attack_bonus(minion.definition.weapons[0])).is_equal(4)
	assert_int(minion.damage_modifier(minion.definition.weapons[0])).is_equal(2)


func test_every_weapon_has_valid_damage_dice() -> void:
	for id: StringName in [&"greatsword", &"flail", &"javelin", &"scimitar", &"shortbow", &"dagger"]:
		(
			assert_object(DiceExpression.parse(_registry.weapon(id).damage_dice))
			. override_failure_message("Dés invalides pour %s" % id)
			. is_not_null()
		)


func _feature_ids(definition: CharacterDef) -> Array[StringName]:
	var ids: Array[StringName] = []
	for feature in definition.features:
		ids.append(feature.id)
	return ids
