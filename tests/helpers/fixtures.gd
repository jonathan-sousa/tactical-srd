## Fiches de test construites dans le code, conformes au tableau « Fiches de
## la v1 » du brief. Les .tres du jeu arrivent au J2 ; ces fiches permettent
## de tester le moteur sans rien charger depuis le disque.
extends RefCounted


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
	spell.level = 1
	spell.range_feet = 120
	spell.darts = 3
	spell.darts_per_level = 1
	spell.dart_damage = "1d4+1"
	spell.damage_type = DamageType.Type.FORCE
	return spell


## Baguette de projectiles magiques, conforme à
## data/magic_items/wand_of_magic_missiles.tres : 7 charges, 3 au plus d'un
## coup.
static func wand() -> MagicItemDef:
	var wand := MagicItemDef.new()
	wand.id = &"wand_of_magic_missiles"
	wand.display_name = "Baguette de projectiles magiques"
	wand.short_name = "Baguette"
	wand.charges = 7
	wand.max_charges_per_use = 3
	wand.crumbles_on_last_charge = true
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


## Armure de cuir, conforme à data/armor/leather_armor.tres.
static func leather_armor() -> ArmorDef:
	var armor := ArmorDef.new()
	armor.id = &"leather_armor"
	armor.display_name = "Armure de cuir"
	armor.category = ArmorDef.Category.LIGHT
	armor.base_armor_class = 11
	return armor


static func fighter() -> CharacterDef:
	var def := CharacterDef.new()
	def.id = &"fighter_lvl1"
	def.display_name = "Guerrier"
	def.hit_die = 10
	def.strength = 17
	def.dexterity = 13
	def.constitution = 15
	def.intelligence = 8
	def.wisdom = 12
	def.charisma = 10
	def.max_hp = 12
	def.armor = chain_mail()
	def.speed_feet = 30
	def.proficiency_bonus = 2
	def.initiative_bonus = 1
	def.weapons = [greatsword()]
	def.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_WEAPONS]
	def.saving_throws = [Abilities.Ability.STRENGTH, Abilities.Ability.CONSTITUTION]
	return def


static func goblin() -> CharacterDef:
	var def := CharacterDef.new()
	def.id = &"goblin_warrior"
	def.display_name = "Gobelin guerrier"
	def.strength = 8
	def.dexterity = 15
	def.constitution = 10
	def.intelligence = 10
	def.wisdom = 8
	def.charisma = 8
	def.max_hp = 10
	def.armor_class = 15
	def.speed_feet = 30
	def.proficiency_bonus = 2
	def.initiative_bonus = 2
	def.weapons = [scimitar()]
	def.is_monster = true
	def.creature_type = CharacterDef.FEY
	def.size = CharacterDef.Size.SMALL
	return def


## Gobelin guerrier complet, conforme à data/characters/goblin_warrior.tres :
## arc court, Discrétion +6, Nimble Escape, +1d4 dégâts avec l'avantage.
static func full_goblin() -> CharacterDef:
	var def := goblin()
	def.weapons = [scimitar(), shortbow()]
	def.skill_bonuses = {CharacterDef.STEALTH: 6}
	def.traits = [CharacterDef.NIMBLE_ESCAPE]
	def.advantage_damage_dice = "1d4"
	return def


## Sbire gobelin, conforme à data/characters/goblin_minion.tres : 3 dagues
## (corps à corps ou lancer), CA 12, 7 PV, Discrétion +6, Nimble Escape.
static func minion() -> CharacterDef:
	var def := goblin()
	def.id = &"goblin_minion"
	def.display_name = "Sbire gobelin"
	def.max_hp = 7
	def.armor_class = 12
	def.weapons = [dagger()]
	def.weapon_quantities = {&"dagger": 3}
	def.skill_bonuses = {CharacterDef.STEALTH: 6}
	def.traits = [CharacterDef.NIMBLE_ESCAPE]
	return def


## Guerrier complet du sprint 2, conforme à data/characters/fighter_lvl1.tres :
## trois armes, Great Weapon Fighting, Savage Attacker, maîtrises, Second
## Wind et Inspiration héroïque. Les tests retirent ce qu'ils n'utilisent pas.
static func full_fighter() -> CharacterDef:
	var def := fighter()
	def.weapons = [greatsword(), flail(), javelin()]
	def.weapon_quantities = {&"javelin": 8}
	def.species = "Humain"
	def.background = "Soldat"
	def.fighting_style = CharacterDef.GREAT_WEAPON_FIGHTING
	def.feats = [CharacterDef.SAVAGE_ATTACKER, CharacterDef.SKILLED]
	def.weapon_masteries = [&"greatsword", &"flail", &"javelin"]
	def.second_wind_uses = 2
	def.heroic_inspiration = true
	# Soldat : Athlétisme, Intimidation ; classe : Perception, Persuasion ;
	# Humain : Médecine (Skillful) ; Discrétion, Acrobaties, Intuition (Skilled).
	def.skill_bonuses = {
		CharacterDef.PERCEPTION: 3,
		CharacterDef.ATHLETICS: 5,
		CharacterDef.MEDICINE: 3,
		CharacterDef.STEALTH: 3,
		CharacterDef.ACROBATICS: 3,
		CharacterDef.INSIGHT: 3,
		CharacterDef.INTIMIDATION: 2,
		CharacterDef.PERSUASION: 2,
	}
	def.skill_proficiencies = [
		CharacterDef.ATHLETICS,
		CharacterDef.INTIMIDATION,
		CharacterDef.PERCEPTION,
		CharacterDef.PERSUASION,
		CharacterDef.MEDICINE,
		CharacterDef.STEALTH,
		CharacterDef.ACROBATICS,
		CharacterDef.INSIGHT,
	]
	return def


## Roublard halfelin, conforme à data/characters/rogue_lvl1.tres : épée
## courte, arc court (20 flèches), 2 dagues, Attaque sournoise 1d6, Vex,
## Chance, Discrétion naturelle et Alert.
static func rogue() -> CharacterDef:
	var def := CharacterDef.new()
	def.id = &"rogue_lvl1"
	def.display_name = "Roublard"
	def.strength = 8
	def.dexterity = 17
	def.constitution = 15
	def.intelligence = 12
	def.wisdom = 13
	def.charisma = 10
	def.size = CharacterDef.Size.SMALL
	def.max_hp = 10
	def.armor = leather_armor()
	def.speed_feet = 30
	def.proficiency_bonus = 2
	def.initiative_bonus = 5
	def.weapons = [shortsword(), shortbow(), dagger()]
	def.weapon_training = [CharacterDef.SIMPLE_WEAPONS, CharacterDef.MARTIAL_FINESSE_OR_LIGHT]
	def.weapon_quantities = {&"dagger": 2, &"shortbow": 20}
	def.species = "Halfelin"
	def.background = "Criminel"
	def.feats = [CharacterDef.ALERT]
	def.weapon_masteries = [&"shortsword", &"shortbow"]
	def.traits = [CharacterDef.HALFLING_LUCK, CharacterDef.NATURALLY_STEALTHY]
	def.sneak_attack_dice = "1d6"
	# Criminel : Escamotage, Discrétion ; classe : Perception, Acrobaties,
	# Persuasion, Tromperie ; Expertise : Discrétion, Perception.
	def.skill_bonuses = {
		CharacterDef.STEALTH: 7,
		CharacterDef.PERCEPTION: 5,
		CharacterDef.ACROBATICS: 5,
		CharacterDef.SLEIGHT_OF_HAND: 5,
		CharacterDef.PERSUASION: 2,
		CharacterDef.DECEPTION: 2,
	}
	def.skill_proficiencies = [
		CharacterDef.SLEIGHT_OF_HAND,
		CharacterDef.STEALTH,
		CharacterDef.PERCEPTION,
		CharacterDef.ACROBATICS,
		CharacterDef.PERSUASION,
		CharacterDef.DECEPTION,
	]
	def.saving_throws = [Abilities.Ability.DEXTERITY, Abilities.Ability.INTELLIGENCE]
	return def


## Rencontre construite dans le code : grille, obstacles, départs.
static func encounter(
	grid_size: Vector2i,
	player_start: Vector2i,
	enemy_cells: Array[Vector2i],
	blocked: Array[Vector2i] = [],
	enemy: CharacterDef = null,
) -> EncounterDef:
	var def := EncounterDef.new()
	def.id = &"test_encounter"
	def.grid_size = grid_size
	def.player_starts = [player_start]
	def.blocked_cells = blocked
	for cell in enemy_cells:
		var placement := EnemyPlacement.new()
		placement.character = enemy if enemy != null else goblin()
		placement.cell = cell
		def.enemies.append(placement)
	return def


## Rencontre d'un groupe : une case de départ par personnage joueur, et des
## ennemis (gobelins de base par défaut).
static func party_encounter(
	grid_size: Vector2i,
	player_starts: Array[Vector2i],
	enemy_cells: Array[Vector2i],
	blocked: Array[Vector2i] = [],
	enemy: CharacterDef = null,
) -> EncounterDef:
	var def := encounter(grid_size, player_starts[0], enemy_cells, blocked, enemy)
	def.player_starts = player_starts
	return def
