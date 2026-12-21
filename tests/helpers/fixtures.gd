## Fiches de test construites dans le code, pour tester le moteur sans rien
## charger depuis le disque. Une aide conforme à une fiche du jeu porte son
## identifiant (`fighter_lvl1()` vaut data/characters/fighter_lvl1.tres, ce que
## vérifie fixtures_parity_test) ; `bare_*` est une fiche réduite, que les
## tests complètent.
extends RefCounted

const MilosFixtures := preload("res://tests/helpers/milos_fixtures.gd")


static func greatsword() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"greatsword"
	weapon.display_name = "Épée à deux mains"
	weapon.damage_dice = "2d6"
	weapon.damage_type = DamageType.Type.SLASHING
	weapon.ability = Abilities.Ability.STRENGTH
	weapon.properties = [WeaponDef.HEAVY, WeaponDef.TWO_HANDED]
	weapon.mastery = WeaponDef.GRAZE
	return weapon


static func flail() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"flail"
	weapon.display_name = "Fléau"
	weapon.damage_dice = "1d8"
	weapon.damage_type = DamageType.Type.BLUDGEONING
	weapon.mastery = WeaponDef.SAP
	return weapon


static func javelin() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"javelin"
	weapon.display_name = "Javelot"
	weapon.damage_dice = "1d6"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.range_normal_feet = 30
	weapon.range_long_feet = 120
	weapon.properties = [WeaponDef.THROWN]
	weapon.mastery = WeaponDef.SLOW
	return weapon


static func shortbow() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"shortbow"
	weapon.display_name = "Arc court"
	weapon.kind = WeaponDef.Kind.RANGED
	weapon.damage_dice = "1d6"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.ability = Abilities.Ability.DEXTERITY
	weapon.range_normal_feet = 80
	weapon.range_long_feet = 320
	weapon.properties = [WeaponDef.AMMUNITION, WeaponDef.TWO_HANDED]
	weapon.mastery = WeaponDef.VEX
	return weapon


static func scimitar() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"scimitar"
	weapon.display_name = "Cimeterre"
	weapon.damage_dice = "1d6"
	weapon.damage_type = DamageType.Type.SLASHING
	weapon.ability = Abilities.Ability.DEXTERITY
	weapon.properties = [WeaponDef.FINESSE, WeaponDef.LIGHT]
	weapon.mastery = WeaponDef.NICK
	return weapon


static func longsword() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"longsword"
	weapon.display_name = "Épée longue"
	weapon.damage_dice = "1d8"
	weapon.versatile_damage_dice = "1d10"
	weapon.damage_type = DamageType.Type.SLASHING
	weapon.properties = [WeaponDef.VERSATILE]
	weapon.mastery = WeaponDef.SAP
	return weapon


static func light_hammer() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"light_hammer"
	weapon.display_name = "Marteau léger"
	weapon.damage_dice = "1d4"
	weapon.damage_type = DamageType.Type.BLUDGEONING
	weapon.range_normal_feet = 20
	weapon.range_long_feet = 60
	weapon.properties = [WeaponDef.LIGHT, WeaponDef.THROWN]
	weapon.mastery = WeaponDef.NICK
	return weapon


static func light_crossbow() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"light_crossbow"
	weapon.display_name = "Arbalète légère"
	weapon.kind = WeaponDef.Kind.RANGED
	weapon.damage_dice = "1d8"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.ability = Abilities.Ability.DEXTERITY
	weapon.range_normal_feet = 80
	weapon.range_long_feet = 320
	weapon.properties = [WeaponDef.AMMUNITION, WeaponDef.LOADING, WeaponDef.TWO_HANDED]
	weapon.mastery = WeaponDef.SLOW
	return weapon


static func club() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"club"
	weapon.display_name = "Gourdin"
	weapon.damage_dice = "1d4"
	weapon.damage_type = DamageType.Type.BLUDGEONING
	weapon.properties = [WeaponDef.LIGHT]
	weapon.mastery = WeaponDef.SLOW
	return weapon


static func mace() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"mace"
	weapon.display_name = "Masse d'armes"
	weapon.damage_dice = "1d6"
	weapon.damage_type = DamageType.Type.BLUDGEONING
	weapon.mastery = WeaponDef.SAP
	return weapon


static func shortsword() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.category = WeaponDef.Category.MARTIAL
	weapon.id = &"shortsword"
	weapon.display_name = "Épée courte"
	weapon.damage_dice = "1d6"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.ability = Abilities.Ability.DEXTERITY
	weapon.properties = [WeaponDef.FINESSE, WeaponDef.LIGHT]
	weapon.mastery = WeaponDef.VEX
	return weapon


static func dagger() -> WeaponDef:
	var weapon := WeaponDef.new()
	weapon.id = &"dagger"
	weapon.display_name = "Dague"
	weapon.damage_dice = "1d4"
	weapon.damage_type = DamageType.Type.PIERCING
	weapon.ability = Abilities.Ability.DEXTERITY
	weapon.range_normal_feet = 20
	weapon.range_long_feet = 60
	weapon.properties = [WeaponDef.FINESSE, WeaponDef.LIGHT, WeaponDef.THROWN]
	weapon.mastery = WeaponDef.NICK
	return weapon


## Projectile magique, conforme à data/spells/magic_missile.tres.
static func magic_missile() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"magic_missile"
	spell.display_name = "Projectile magique"
	spell.verbal = true
	spell.somatic = true
	spell.level = 1
	spell.range_feet = 120
	spell.darts = 3
	spell.darts_per_level = 1
	spell.damage_dice = "1d4+1"
	spell.damage_type = DamageType.Type.FORCE
	return spell


## Mains brûlantes, conforme à data/spells/burning_hands.tres : cône de
## 15 ft, sauvegarde de Dextérité, 3d6 de feu.
static func burning_hands() -> SpellDef:
	return _area_spell(
		&"burning_hands", "Mains brûlantes", Area.Shape.CONE, Abilities.Ability.DEXTERITY, "3d6", DamageType.Type.FIRE
	)


## Vague tonnante, conforme à data/spells/thunderwave.tres : cube de 15 ft,
## sauvegarde de Constitution, 2d8 de tonnerre, poussée de 10 ft.
static func thunderwave() -> SpellDef:
	var spell := _area_spell(
		&"thunderwave",
		"Vague tonnante",
		Area.Shape.CUBE,
		Abilities.Ability.CONSTITUTION,
		"2d8",
		DamageType.Type.THUNDER
	)
	spell.push_feet = 10
	return spell


static func _area_spell(
	id: StringName,
	display_name: String,
	shape: Area.Shape,
	save_ability: Abilities.Ability,
	damage_dice: String,
	damage_type: DamageType.Type
) -> SpellDef:
	var spell := SpellDef.new()
	spell.id = id
	spell.display_name = display_name
	spell.verbal = true
	spell.somatic = true
	spell.level = 1
	spell.range_feet = 0
	spell.darts = 0
	spell.darts_per_level = 0
	spell.damage_dice = damage_dice
	spell.damage_type = damage_type
	spell.area_shape = shape
	spell.area_feet = 15
	spell.save_ability = save_ability
	return spell


## Bouclier, conforme à data/spells/shield.tres : réaction, +5 à la CA.
static func shield() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"shield"
	spell.display_name = "Bouclier"
	spell.verbal = true
	spell.somatic = true
	spell.level = 1
	spell.casting_time = SpellDef.CastingTime.REACTION
	spell.range_feet = 0
	spell.darts = 0
	spell.darts_per_level = 0
	spell.damage_dice = ""
	return spell


## Soins, conforme à data/spells/cure_wounds.tres : au contact, 2d8 PV plus
## le modificateur d'incantation.
static func cure_wounds() -> SpellDef:
	return _healing_spell(&"cure_wounds", "Soins", 1, 5, "2d8")


## Mot de guérison, conforme à data/spells/healing_word.tres : action bonus,
## 60 ft, 2d4 PV plus le modificateur d'incantation, sans composante
## somatique.
static func healing_word() -> SpellDef:
	var spell := _healing_spell(&"healing_word", "Mot de guérison", 1, 60, "2d4")
	spell.somatic = false
	spell.casting_time = SpellDef.CastingTime.BONUS_ACTION
	return spell


## Épargner les mourants, conforme à data/spells/spare_the_dying.tres : sort
## mineur, 15 ft, stabilise un mourant.
static func spare_the_dying() -> SpellDef:
	var spell := _healing_spell(&"spare_the_dying", "Épargner les mourants", 0, 15, "")
	spell.stabilizes = true
	return spell


static func _healing_spell(
	id: StringName, display_name: String, level: int, range_feet: int, healing_dice: String
) -> SpellDef:
	var spell := SpellDef.new()
	spell.id = id
	spell.display_name = display_name
	spell.verbal = true
	spell.somatic = true
	spell.level = level
	spell.range_feet = range_feet
	spell.darts = 0
	spell.darts_per_level = 0
	spell.damage_dice = ""
	spell.healing_dice = healing_dice
	return spell


## Trait de feu, conforme à data/spells/fire_bolt.tres : sort mineur,
## attaque de sort à distance, 120 ft, 1d10 de feu.
static func fire_bolt() -> SpellDef:
	return _cantrip(&"fire_bolt", "Trait de feu", 120, SpellDef.Attack.RANGED, "1d10", DamageType.Type.FIRE, &"")


## Rayon de givre, conforme à data/spells/ray_of_frost.tres : 60 ft, 1d8 de
## froid, vitesse réduite.
static func ray_of_frost() -> SpellDef:
	return _cantrip(
		&"ray_of_frost", "Rayon de givre", 60, SpellDef.Attack.RANGED, "1d8", DamageType.Type.COLD, Effect.SLOWED
	)


## Poigne électrique, conforme à data/spells/shocking_grasp.tres : attaque
## de sort au corps à corps, 1d8 de foudre, plus d'attaque d'opportunité.
static func shocking_grasp() -> SpellDef:
	return _cantrip(
		&"shocking_grasp",
		"Poigne électrique",
		5,
		SpellDef.Attack.MELEE,
		"1d8",
		DamageType.Type.LIGHTNING,
		Effect.SHOCKED
	)


## Flamme sacrée, conforme à data/spells/sacred_flame.tres : sort mineur,
## 60 ft, sauvegarde de Dextérité, 1d8 radiants.
static func sacred_flame() -> SpellDef:
	var spell := _cantrip(
		&"sacred_flame", "Flamme sacrée", 60, SpellDef.Attack.NONE, "1d8", DamageType.Type.RADIANT, &""
	)
	spell.targeted = true
	spell.save_ability = Abilities.Ability.DEXTERITY
	return spell


## Éclair traçant, conforme à data/spells/guiding_bolt.tres : niveau 1,
## attaque de sort à distance, 120 ft, 4d6 radiants, la cible éclairée.
static func guiding_bolt() -> SpellDef:
	var spell := _cantrip(
		&"guiding_bolt", "Éclair traçant", 120, SpellDef.Attack.RANGED, "4d6", DamageType.Type.RADIANT, Effect.GUIDED
	)
	spell.level = 1
	return spell


## Bénédiction : jusqu'à trois créatures à 30 ft, +1d4 aux jets d'attaque et
## de sauvegarde, Concentration une minute.
static func bless() -> SpellDef:
	var spell := SpellDef.new()
	spell.id = &"bless"
	spell.display_name = "Bénédiction"
	spell.level = 1
	spell.range_feet = 30
	spell.darts = 3
	spell.darts_per_level = 1
	spell.damage_dice = ""
	spell.target_effect = Effect.BLESSED
	spell.concentration_rounds = 10
	return spell


static func _cantrip(
	id: StringName,
	display_name: String,
	range_feet: int,
	attack: SpellDef.Attack,
	damage_dice: String,
	damage_type: DamageType.Type,
	effect_on_hit: StringName
) -> SpellDef:
	var spell := SpellDef.new()
	spell.id = id
	spell.display_name = display_name
	spell.verbal = true
	spell.somatic = true
	spell.level = 0
	spell.range_feet = range_feet
	spell.attack = attack
	spell.darts = 1
	spell.darts_per_level = 0
	spell.damage_dice = damage_dice
	spell.damage_type = damage_type
	spell.effect_on_hit = effect_on_hit
	return spell


## Baguette de projectiles magiques, conforme à
## data/magic_items/wand_of_magic_missiles.tres : 7 charges, 3 au plus d'un
## coup.
static func wand_of_magic_missiles() -> MagicItemDef:
	var wand := MagicItemDef.new()
	wand.id = &"wand_of_magic_missiles"
	wand.display_name = "Baguette de projectiles magiques"
	wand.short_name = "Baguette"
	wand.charges = 7
	wand.max_charges_per_use = 3
	wand.crumbles_on_last_charge = true
	wand.dawn_recharge = "1d6+1"
	wand.spell = magic_missile()
	return wand


## Cotte de mailles, conforme à data/armor/chain_mail.tres.
static func chain_mail() -> ArmorDef:
	var armor := ArmorDef.new()
	armor.id = &"chain_mail"
	armor.display_name = "Cotte de mailles"
	armor.category = ArmorDef.Category.HEAVY
	armor.base_armor_class = 16
	armor.stealth_disadvantage = true
	armor.strength_required = 13
	return armor


## Bouclier, conforme à data/armor/shield.tres (`shield` est le sort).
static func shield_armor() -> ArmorDef:
	var armor := ArmorDef.new()
	armor.id = &"shield"
	armor.display_name = "Bouclier"
	armor.category = ArmorDef.Category.SHIELD
	armor.base_armor_class = 2
	return armor


## Armure de cuir, conforme à data/armor/leather_armor.tres.
static func studded_leather_armor() -> ArmorDef:
	var armor := ArmorDef.new()
	armor.id = &"studded_leather_armor"
	armor.display_name = "Armure de cuir clouté"
	armor.category = ArmorDef.Category.LIGHT
	armor.base_armor_class = 12
	return armor


static func leather_armor() -> ArmorDef:
	var armor := ArmorDef.new()
	armor.id = &"leather_armor"
	armor.display_name = "Armure de cuir"
	armor.category = ArmorDef.Category.LIGHT
	armor.base_armor_class = 11
	return armor


## Capacité construite dans le code, conforme à data/features/<id>.tres pour
## ce que lisent les règles : identifiant, utilisations, dés
## (fixtures_parity_test). Le nom et la description ne sont que dans les
## .tres : ici, le nom est l'identifiant.
static func feature(id: StringName) -> Feature:
	var built: Feature
	match id:
		Feature.SECOND_WIND:
			var second_wind := SecondWindFeature.new()
			second_wind.healing_dice = "1d10"
			second_wind.uses = 2
			second_wind.short_rest_regain = 1
			built = second_wind
		Feature.SNEAK_ATTACK:
			var sneak_attack := SneakAttackFeature.new()
			sneak_attack.dice = "1d6"
			sneak_attack.once_per_turn = true
			built = sneak_attack
		Feature.ADVANTAGE_DAMAGE:
			var advantage_damage := AdvantageDamageFeature.new()
			advantage_damage.dice = "1d4"
			built = advantage_damage
		Feature.HEROIC_INSPIRATION:
			built = Feature.new()
			built.uses = 1
		Feature.INNATE_SORCERY:
			built = Feature.new()
			built.uses = 2
		Feature.TACTICAL_MIND:
			built = TacticalMindFeature.new()
		Feature.FONT_OF_MAGIC:
			built = Feature.new()
			built.uses = 2
		Feature.METAMAGIC:
			var metamagic := MetamagicFeature.new()
			metamagic.options = [MetamagicFeature.CAREFUL_SPELL, MetamagicFeature.QUICKENED_SPELL]
			built = metamagic
		Feature.CHANNEL_DIVINITY:
			built = Feature.new()
			built.uses = 2
			built.short_rest_regain = 1
		Feature.ACTION_SURGE:
			built = Feature.new()
			built.uses = 1
			built.short_rest_regain = 1
		Feature.NIMBLE_ESCAPE:
			var nimble_escape := BonusActionsFeature.new()
			nimble_escape.actions = [StandardAction.DISENGAGE, HideAction.ID]
			built = nimble_escape
		Feature.CUNNING_ACTION:
			var cunning_action := BonusActionsFeature.new()
			cunning_action.actions = [StandardAction.DASH, StandardAction.DISENGAGE, HideAction.ID]
			built = cunning_action
		Feature.NATURALLY_STEALTHY:
			built = NaturallyStealthyFeature.new()
		Feature.HALFLING_LUCK:
			built = HalflingLuckFeature.new()
		Feature.ALERT:
			built = AlertFeature.new()
		Feature.SAVAGE_ATTACKER:
			built = SavageAttackerFeature.new()
			built.once_per_turn = true
		Feature.SPELLCASTING:
			var spellcasting := SpellcastingFeature.new()
			spellcasting.uses = 2
			built = spellcasting
		Feature.GREAT_WEAPON_FIGHTING:
			var great_weapon_fighting := GreatWeaponFightingFeature.new()
			great_weapon_fighting.die_floor = 3
			built = great_weapon_fighting
		Feature.TWO_WEAPON_FIGHTING:
			built = TwoWeaponFightingFeature.new()
		Feature.GNOMISH_CUNNING:
			var cunning := SavingThrowAdvantageFeature.new()
			cunning.abilities = [Abilities.Ability.INTELLIGENCE, Abilities.Ability.WISDOM, Abilities.Ability.CHARISMA]
			built = cunning
		Feature.DWARVEN_RESILIENCE:
			var resilience := SavingThrowAdvantageFeature.new()
			resilience.conditions = [Effect.POISONED]
			built = resilience
		Feature.FEY_ANCESTRY:
			var ancestry := SavingThrowAdvantageFeature.new()
			ancestry.conditions = [Effect.CHARMED]
			built = ancestry
		Feature.MAGIC_INITIATE_CLERIC:
			var cleric_initiate := MagicInitiateFeature.new()
			cleric_initiate.uses = 1
			cleric_initiate.spell = cure_wounds()
			built = cleric_initiate
		&"hold_person_per_day", &"command_per_day", &"pact_blade":
			built = MilosFixtures.feature(id)
		Feature.MAGIC_INITIATE_WIZARD:
			var wizard_initiate := MagicInitiateFeature.new()
			wizard_initiate.uses = 1
			wizard_initiate.spell = shield()
			built = wizard_initiate
		_:
			built = Feature.new()
	built.id = id
	built.display_name = str(id)
	return built


## Capacités construites dans le code, dans cet ordre.
static func features(ids: Array[StringName]) -> Array[Feature]:
	var built: Array[Feature] = []
	for id in ids:
		built.append(feature(id))
	return built


## Retire une capacité d'une fiche de test (les tests retirent ce qu'ils
## n'utilisent pas : Savage Attacker ouvrirait une décision).
static func remove_feature(definition: CharacterDef, id: StringName) -> void:
	var kept: Array[Feature] = []
	for candidate in definition.features:
		if candidate.id != id:
			kept.append(candidate)
	definition.features = kept


## Ajoute une capacité à une fiche de test, si elle ne l'a pas déjà.
static func add_feature(definition: CharacterDef, id: StringName) -> void:
	if not definition.has_feature(id):
		definition.features.append(feature(id))


## Guerrier réduit : l'espadon seul, sans capacité.
static func bare_fighter() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"fighter_lvl1"
	definition.display_name = "Guerrier"
	definition.hit_die = 10
	definition.strength = 17
	definition.dexterity = 13
	definition.constitution = 15
	definition.intelligence = 8
	definition.wisdom = 12
	definition.charisma = 10
	definition.max_hp = 12
	definition.armor = chain_mail()
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 1
	definition.weapons = [greatsword()]
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_WEAPONS]
	definition.saving_throws = [Abilities.Ability.STRENGTH, Abilities.Ability.CONSTITUTION]
	return definition


## Gobelin guerrier réduit : le cimeterre seul, sans capacité.
static func bare_goblin() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"goblin_warrior"
	definition.display_name = "Gobelin guerrier"
	definition.strength = 8
	definition.dexterity = 15
	definition.constitution = 10
	definition.intelligence = 10
	definition.wisdom = 8
	definition.charisma = 8
	definition.max_hp = 10
	definition.armor_class = 15
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 2
	definition.weapons = [scimitar()]
	definition.monster = true
	definition.creature_type = CharacterDef.FEY
	definition.size = CharacterDef.Size.SMALL
	return definition


## Gobelin guerrier, conforme à data/characters/goblin_warrior.tres :
## arc court, Discrétion +6, Nimble Escape, +1d4 dégâts avec l'avantage.
static func goblin_warrior() -> CharacterDef:
	var definition := bare_goblin()
	definition.weapons = [scimitar(), shortbow()]
	definition.skill_bonuses = {CharacterDef.STEALTH: 6}
	definition.features = features([Feature.NIMBLE_ESCAPE, Feature.ADVANTAGE_DAMAGE])
	return definition


## Sbire gobelin, conforme à data/characters/goblin_minion.tres : 3 dagues
## (corps à corps ou lancer), CA 12, 7 PV, Discrétion +6, Nimble Escape.
static func goblin_minion() -> CharacterDef:
	var definition := bare_goblin()
	definition.id = &"goblin_minion"
	definition.display_name = "Sbire gobelin"
	definition.max_hp = 7
	definition.armor_class = 12
	definition.weapons = [dagger()]
	definition.weapon_quantities = {&"dagger": 3}
	definition.skill_bonuses = {CharacterDef.STEALTH: 6}
	definition.features = features([Feature.NIMBLE_ESCAPE])
	return definition


## Racoleur de la presse, conforme à data/characters/press_ganger.tres :
## bloc du Bandit (SRD 5.2.1), CA 12, 11 PV, armé d'un gourdin.
static func press_ganger() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"press_ganger"
	definition.display_name = "Racoleur"
	definition.strength = 11
	definition.dexterity = 12
	definition.constitution = 12
	definition.max_hp = 11
	definition.armor_class = 12
	definition.initiative_bonus = 1
	definition.weapons = [club()]
	definition.monster = true
	return definition


## Chef des racoleurs, conforme à data/characters/press_boss.tres : bloc du
## Tough (SRD 5.2.1), CA 12, 32 PV, masse d'armes, Pack Tactics.
static func press_boss() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"press_boss"
	definition.display_name = "Chef des racoleurs"
	definition.strength = 15
	definition.dexterity = 12
	definition.constitution = 14
	definition.charisma = 11
	definition.max_hp = 32
	definition.armor_class = 12
	definition.initiative_bonus = 1
	definition.weapons = [mace()]
	definition.monster = true
	definition.features = features([Feature.PACK_TACTICS])
	return definition


## Guerrier, conforme à data/characters/fighter_lvl1.tres :
## trois armes, Great Weapon Fighting, Savage Attacker, maîtrises, Second
## Wind et Inspiration héroïque. Les tests retirent ce qu'ils n'utilisent pas.
static func fighter_lvl1() -> CharacterDef:
	var definition := bare_fighter()
	definition.weapons = [greatsword(), flail(), javelin()]
	definition.weapon_quantities = {&"javelin": 8}
	definition.species = "Humain"
	definition.background = "Soldat"
	definition.features = features(
		[
			Feature.GREAT_WEAPON_FIGHTING,
			Feature.SAVAGE_ATTACKER,
			Feature.SKILLED,
			Feature.SECOND_WIND,
			Feature.HEROIC_INSPIRATION,
		]
	)
	definition.weapon_masteries = [&"greatsword", &"flail", &"javelin"]
	# Soldat : Athlétisme, Intimidation ; classe : Perception, Persuasion ;
	# Humain : Médecine (Skillful) ; Discrétion, Acrobaties, Intuition (Skilled).
	definition.skill_bonuses = {
		CharacterDef.PERCEPTION: 3,
		CharacterDef.ATHLETICS: 5,
		CharacterDef.MEDICINE: 3,
		CharacterDef.STEALTH: 3,
		CharacterDef.ACROBATICS: 3,
		CharacterDef.INSIGHT: 3,
		CharacterDef.INTIMIDATION: 2,
		CharacterDef.PERSUASION: 2,
	}
	definition.skill_proficiencies = [
		CharacterDef.ATHLETICS,
		CharacterDef.INTIMIDATION,
		CharacterDef.PERCEPTION,
		CharacterDef.PERSUASION,
		CharacterDef.MEDICINE,
		CharacterDef.STEALTH,
		CharacterDef.ACROBATICS,
		CharacterDef.INSIGHT,
	]
	return definition


## Roublard halfelin, conforme à data/characters/rogue_lvl1.tres : épée
## courte, arc court (20 flèches), 2 dagues, Attaque sournoise 1d6, Vex,
## Chance, Discrétion naturelle et Alert.
static func rogue_lvl1() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"rogue_lvl1"
	definition.display_name = "Roublard"
	definition.strength = 8
	definition.dexterity = 17
	definition.constitution = 15
	definition.intelligence = 12
	definition.wisdom = 13
	definition.charisma = 10
	definition.size = CharacterDef.Size.SMALL
	definition.max_hp = 10
	definition.armor = leather_armor()
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 5
	definition.weapons = [shortsword(), shortbow(), dagger()]
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_FINESSE_OR_LIGHT]
	definition.weapon_quantities = {&"dagger": 2, &"shortbow": 20}
	definition.species = "Halfelin"
	definition.background = "Criminel"
	definition.features = features(
		[Feature.ALERT, Feature.HALFLING_LUCK, Feature.NATURALLY_STEALTHY, Feature.SNEAK_ATTACK]
	)
	definition.weapon_masteries = [&"shortsword", &"shortbow"]
	# Criminel : Escamotage, Discrétion ; classe : Perception, Acrobaties,
	# Persuasion, Tromperie ; Expertise : Discrétion, Perception.
	definition.skill_bonuses = {
		CharacterDef.STEALTH: 7,
		CharacterDef.PERCEPTION: 5,
		CharacterDef.ACROBATICS: 5,
		CharacterDef.SLEIGHT_OF_HAND: 5,
		CharacterDef.PERSUASION: 2,
		CharacterDef.DECEPTION: 2,
	}
	definition.skill_proficiencies = [
		CharacterDef.SLEIGHT_OF_HAND,
		CharacterDef.STEALTH,
		CharacterDef.PERCEPTION,
		CharacterDef.ACROBATICS,
		CharacterDef.PERSUASION,
		CharacterDef.DECEPTION,
	]
	definition.saving_throws = [Abilities.Ability.DEXTERITY, Abilities.Ability.INTELLIGENCE]
	return definition


## Malevir, Ensorceleur elfe (haut-elfe), historique Sage, conforme à
## data/characters/malevir_lvl1.tres : tableau standard de l'Ensorceleur,
## +2 CON et +1 SAG (Sage), deux dagues ; quatre sorts mineurs dont trois
## joués, Sorcellerie innée, deux sorts préparés (Projectile magique, Mains
## brûlantes) et Bouclier par Magic Initiate (Magicien) ; Perception par Sens
## aiguisés.
static func malevir_lvl1() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"malevir_lvl1"
	definition.display_name = "Malevir"
	definition.strength = 10
	definition.dexterity = 13
	definition.constitution = 16
	definition.intelligence = 8
	definition.wisdom = 13
	definition.charisma = 15
	definition.max_hp = 9
	definition.hit_die = 6
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 1
	definition.weapons = [dagger()]
	definition.weapon_quantities = {&"dagger": 2}
	definition.species = "Elfe"
	definition.background = "Sage"
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS]
	definition.features = features(
		[
			Feature.SPELLCASTING,
			Feature.INNATE_SORCERY,
			Feature.MAGIC_INITIATE_WIZARD,
			Feature.KEEN_SENSES,
			Feature.FEY_ANCESTRY,
		]
	)
	definition.spells = [fire_bolt(), ray_of_frost(), shocking_grasp(), magic_missile(), burning_hands(), shield()]
	definition.spellcasting_ability = Abilities.Ability.CHARISMA
	definition.skill_bonuses = {
		CharacterDef.ARCANA: 1,
		CharacterDef.HISTORY: 1,
		CharacterDef.INSIGHT: 3,
		CharacterDef.PERCEPTION: 3,
		CharacterDef.PERSUASION: 4,
	}
	definition.skill_proficiencies = [
		CharacterDef.ARCANA,
		CharacterDef.HISTORY,
		CharacterDef.PERSUASION,
		CharacterDef.INSIGHT,
		CharacterDef.PERCEPTION
	]
	definition.saving_throws = [Abilities.Ability.CONSTITUTION, Abilities.Ability.CHARISMA]
	return definition


## Thorgrim, Clerc nain (Ordre divin : Protecteur), historique Acolyte,
## conforme à data/characters/thorgrim_lvl1.tres : tableau standard du Clerc,
## +2 SAG et +1 CHA (Acolyte), cotte de mailles et épée longue ; Épargner les
## mourants, Flamme sacrée, Mot de guérison, Éclair traçant, et Soins par
## Magic Initiate (Clerc) ; +1 PV
## (Robustesse naine).
static func thorgrim_lvl1() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"thorgrim_lvl1"
	definition.display_name = "Thorgrim"
	definition.strength = 14
	definition.dexterity = 8
	definition.constitution = 13
	definition.intelligence = 10
	definition.wisdom = 17
	definition.charisma = 13
	definition.max_hp = 10
	definition.hit_die = 8
	definition.armor = chain_mail()
	definition.shield = shield_armor()
	definition.holy_symbol_on_shield = true
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = -1
	definition.weapons = [longsword()]
	definition.species = "Nain"
	definition.background = "Acolyte"
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_WEAPONS]
	definition.features = features(
		[Feature.SPELLCASTING, Feature.MAGIC_INITIATE_CLERIC, Feature.DWARVEN_TOUGHNESS, Feature.DWARVEN_RESILIENCE]
	)
	definition.damage_resistances = [DamageType.Type.POISON]
	definition.spells = [spare_the_dying(), sacred_flame(), cure_wounds(), healing_word(), guiding_bolt(), bless()]
	definition.spellcasting_ability = Abilities.Ability.WISDOM
	definition.skill_bonuses = {
		CharacterDef.INSIGHT: 5, CharacterDef.MEDICINE: 5, CharacterDef.PERSUASION: 3, CharacterDef.RELIGION: 2
	}
	definition.skill_proficiencies = [
		CharacterDef.INSIGHT, CharacterDef.RELIGION, CharacterDef.MEDICINE, CharacterDef.PERSUASION
	]
	definition.saving_throws = [Abilities.Ability.WISDOM, Abilities.Ability.CHARISMA]
	return definition


## Rollo, Guerrier gnome, historique Soldat, conforme à
## data/characters/rollo_lvl1.tres : tableau standard du Guerrier, +2 FOR et
## +1 CON (Soldat), cuir clouté, deux marteaux légers en main et un arc
## court ; Two-Weapon Fighting, Savage Attacker, Second souffle, Ruse gnome.
static func rollo_lvl1() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"rollo_lvl1"
	definition.display_name = "Rollo"
	definition.strength = 17
	definition.dexterity = 14
	definition.constitution = 14
	definition.intelligence = 8
	definition.wisdom = 10
	definition.charisma = 12
	definition.size = CharacterDef.Size.SMALL
	definition.max_hp = 12
	definition.hit_die = 10
	definition.armor = studded_leather_armor()
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 2
	var hammer := light_hammer()
	definition.weapons = [hammer, shortbow()]
	definition.weapon_quantities = {&"light_hammer": 2, &"shortbow": 20}
	definition.held_at_start = [hammer, hammer]
	definition.species = "Gnome"
	definition.background = "Soldat"
	definition.features = features(
		[Feature.TWO_WEAPON_FIGHTING, Feature.SAVAGE_ATTACKER, Feature.SECOND_WIND, Feature.GNOMISH_CUNNING]
	)
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_WEAPONS]
	definition.weapon_masteries = [&"light_hammer", &"shortbow", &"dagger"]
	definition.skill_bonuses = {
		CharacterDef.ACROBATICS: 4, CharacterDef.ATHLETICS: 5, CharacterDef.INTIMIDATION: 3, CharacterDef.PERCEPTION: 2
	}
	definition.skill_proficiencies = [
		CharacterDef.ATHLETICS, CharacterDef.INTIMIDATION, CharacterDef.ACROBATICS, CharacterDef.PERCEPTION
	]
	definition.saving_throws = [Abilities.Ability.STRENGTH, Abilities.Ability.CONSTITUTION]
	return definition


## Alaina, Roublarde humaine, historique Criminelle, conforme à
## data/characters/alaina_lvl1.tres : tableau standard du Roublard, +2 DEX et
## +1 CON (Criminelle), armure de cuir, deux épées courtes en main et une
## arbalète légère ; Alert, Attaque sournoise, Skilled (Polyvalente de
## l'Humain) et Inspiration héroïque (Ingénieuse) ; Expertise en Discrétion
## et Escamotage.
static func alaina_lvl1() -> CharacterDef:
	var definition := CharacterDef.new()
	definition.id = &"alaina_lvl1"
	definition.display_name = "Alaina"
	definition.strength = 12
	definition.dexterity = 17
	definition.constitution = 14
	definition.intelligence = 14
	definition.wisdom = 10
	definition.charisma = 8
	definition.max_hp = 10
	definition.hit_die = 8
	definition.armor = leather_armor()
	definition.speed_feet = 30
	definition.proficiency_bonus = 2
	definition.initiative_bonus = 5
	var sword := shortsword()
	definition.weapons = [sword, light_crossbow()]
	definition.weapon_quantities = {&"light_crossbow": 20, &"shortsword": 2}
	definition.held_at_start = [sword, sword]
	definition.species = "Humaine"
	definition.background = "Criminelle"
	definition.features = features([Feature.ALERT, Feature.SNEAK_ATTACK, Feature.SKILLED, Feature.HEROIC_INSPIRATION])
	definition.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_FINESSE_OR_LIGHT]
	definition.weapon_masteries = [&"shortsword", &"light_crossbow"]
	definition.skill_bonuses = {
		CharacterDef.ACROBATICS: 5,
		CharacterDef.ATHLETICS: 3,
		CharacterDef.DECEPTION: 1,
		CharacterDef.INSIGHT: 2,
		CharacterDef.INTIMIDATION: 1,
		CharacterDef.MEDICINE: 2,
		CharacterDef.PERCEPTION: 2,
		CharacterDef.PERSUASION: 1,
		CharacterDef.SLEIGHT_OF_HAND: 7,
		CharacterDef.STEALTH: 7,
	}
	definition.skill_proficiencies = [
		CharacterDef.SLEIGHT_OF_HAND,
		CharacterDef.STEALTH,
		CharacterDef.ACROBATICS,
		CharacterDef.DECEPTION,
		CharacterDef.PERCEPTION,
		CharacterDef.INSIGHT,
		CharacterDef.PERSUASION,
		CharacterDef.ATHLETICS,
		CharacterDef.INTIMIDATION,
		CharacterDef.MEDICINE,
	]
	definition.saving_throws = [Abilities.Ability.DEXTERITY, Abilities.Ability.INTELLIGENCE]
	return definition


## Rencontre construite dans le code : grille, obstacles, départs.
static func encounter(
	grid_size: Vector2i,
	player_start: Vector2i,
	enemy_cells: Array[Vector2i],
	blocked: Array[Vector2i] = [],
	enemy: CharacterDef = null,
) -> EncounterDef:
	var definition := EncounterDef.new()
	definition.id = &"test_encounter"
	definition.grid_size = grid_size
	definition.player_starts = [player_start]
	definition.blocked_cells = blocked
	for cell in enemy_cells:
		var placement := EnemyPlacement.new()
		placement.character = enemy if enemy != null else bare_goblin()
		placement.cell = cell
		definition.enemies.append(placement)
	return definition


## Rencontre d'un groupe : une case de départ par personnage joueur, et des
## ennemis (gobelins de base par défaut).
static func party_encounter(
	grid_size: Vector2i,
	player_starts: Array[Vector2i],
	enemy_cells: Array[Vector2i],
	blocked: Array[Vector2i] = [],
	enemy: CharacterDef = null,
) -> EncounterDef:
	var definition := encounter(grid_size, player_starts[0], enemy_cells, blocked, enemy)
	definition.player_starts = player_starts
	return definition


## Combat d'un seul personnage, à ses PV maximum, par le chemin du jeu
## (CombatState.create_party).
static func solo_combat(encounter: EncounterDef, definition: CharacterDef) -> CombatState:
	var definitions: Array[CharacterDef] = [definition]
	return CombatState.create_party(encounter, definitions)
