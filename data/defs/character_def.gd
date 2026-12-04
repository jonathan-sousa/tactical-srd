## Fiche d'un personnage ou d'un monstre, sauvegardée en .tres.
##
## Immuable pendant le combat : l'état qui change (PV, position) vit dans
## `Combatant`. Voir weapon_def.gd pour la notion de Resource.
class_name CharacterDef
extends Resource

## Tailles de créature (SRD « Creature Size »).
enum Size { TINY, SMALL, MEDIUM, LARGE, HUGE, GARGANTUAN }

## Style de combat du Guerrier : les 1 et 2 des dés de dégâts d'une arme de
## corps à corps tenue à deux mains comptent comme des 3.
const GREAT_WEAPON_FIGHTING := &"great_weapon_fighting"
## Don d'origine (historique Soldat) : une fois par tour, lancer deux fois
## les dés de dégâts de l'arme et garder l'un des deux résultats.
const SAVAGE_ATTACKER := &"savage_attacker"
## Trait du Gobelin : se désengager ou se cacher par une action bonus.
const NIMBLE_ESCAPE := &"nimble_escape"
## Don d'origine (historique Criminel) : maîtrise ajoutée à l'initiative
## (comptée dans `initiative_bonus`), et échange d'initiative avec un allié
## juste après le jet.
const ALERT := &"alert"
## Trait du Halfelin : un 1 sur le d20 d'un test d20 est relancé, et le
## nouveau jet s'impose.
const HALFLING_LUCK := &"halfling_luck"
## Trait du Halfelin : peut se cacher derrière une créature d'au moins une
## taille de plus que lui.
const NATURALLY_STEALTHY := &"naturally_stealthy"
## Don d'origine (Versatile de l'Humain) : trois compétences maîtrisées en
## plus (comptées dans `skill_bonuses`).
const SKILLED := &"skilled"

## Maîtrise des armes (SRD « Weapon Proficiency ») : armes courantes,
## armes de guerre, ou seulement les armes de guerre Finesse ou Légères
## (Roublard).
const SIMPLE_WEAPONS := &"simple"
const MARTIAL_WEAPONS := &"martial"
const MARTIAL_FINESSE_OR_LIGHT := &"martial_finesse_or_light"

# Compétences utilisées en combat, et la caractéristique de chacune.
const STEALTH := &"stealth"
const PERCEPTION := &"perception"
const MEDICINE := &"medicine"
## Pour se libérer d'une prise (SRD « Grappling ») : Force (Athlétisme) ou
## Dextérité (Acrobaties).
const ATHLETICS := &"athletics"
const ACROBATICS := &"acrobatics"
## Pour influencer un monstre (SRD « Influence »).
const INTIMIDATION := &"intimidation"
const PERSUASION := &"persuasion"
## Sans usage en combat : sur la fiche seulement, mais on peut aider un
## allié avec (action Aider).
const INSIGHT := &"insight"
const DECEPTION := &"deception"
const SLEIGHT_OF_HAND := &"sleight_of_hand"
## Connaissances (action Étudier) : table « Areas of Knowledge » du SRD.
const ARCANA := &"arcana"
const HISTORY := &"history"
const NATURE := &"nature"
const RELIGION := &"religion"
const SKILL_ABILITIES: Dictionary[StringName, Abilities.Ability] = {
	STEALTH: Abilities.Ability.DEXTERITY,
	PERCEPTION: Abilities.Ability.WISDOM,
	MEDICINE: Abilities.Ability.WISDOM,
	ATHLETICS: Abilities.Ability.STRENGTH,
	ACROBATICS: Abilities.Ability.DEXTERITY,
	INSIGHT: Abilities.Ability.WISDOM,
	INTIMIDATION: Abilities.Ability.CHARISMA,
	PERSUASION: Abilities.Ability.CHARISMA,
	DECEPTION: Abilities.Ability.CHARISMA,
	SLEIGHT_OF_HAND: Abilities.Ability.DEXTERITY,
	ARCANA: Abilities.Ability.INTELLIGENCE,
	HISTORY: Abilities.Ability.INTELLIGENCE,
	NATURE: Abilities.Ability.INTELLIGENCE,
	RELIGION: Abilities.Ability.INTELLIGENCE,
}

## Types de créature (SRD « Creature Type ») utilisés par le jeu.
const HUMANOID := &"humanoid"
const FEY := &"fey"
## Compétence qui renseigne sur chaque type de créature (table « Areas of
## Knowledge » du SRD, action Étudier).
const KNOWLEDGE_SKILLS: Dictionary[StringName, StringName] = {
	&"aberration": ARCANA,
	&"construct": ARCANA,
	&"elemental": ARCANA,
	FEY: ARCANA,
	&"monstrosity": ARCANA,
	&"giant": HISTORY,
	HUMANOID: HISTORY,
	&"beast": NATURE,
	&"dragon": NATURE,
	&"ooze": NATURE,
	&"plant": NATURE,
	&"celestial": RELIGION,
	&"fiend": RELIGION,
	&"undead": RELIGION,
}

## Identifiant stable, utilisé par la sauvegarde et le registre de données.
@export var id: StringName
@export var display_name: String
## Nom court pour la barre d'initiative (« Sbire »). Vide : `display_name`.
@export var short_name: String
## Image du pion. Vide jusqu'aux placeholders du J3.
@export var sprite: Texture2D

# Note Godot : @export_group ne fait que regrouper les champs dans l'inspecteur.
@export_group("Caractéristiques")
@export var strength: int = 10
@export var dexterity: int = 10
@export var constitution: int = 10
@export var intelligence: int = 10
@export var wisdom: int = 10
@export var charisma: int = 10

@export_group("Combat")
@export var size: Size = Size.MEDIUM
## Type de créature (constantes ci-dessus) : Fée pour les gobelins.
@export var creature_type: StringName = HUMANOID
@export var max_hp: int = 1
## Dé de vie de la classe, en nombre de faces (d10 Guerrier, d8 Roublard).
## Un dé de vie par niveau, dépensé au repos court.
@export var hit_die: int = 8
## Armure portée (cotte de mailles du Guerrier, cuir du Roublard), ou
## aucune : elle donne la CA (Combatant.armor_class).
@export var armor: ArmorDef
## CA du bloc de statistiques d'un monstre, sans armure décrite (décision de
## MJ, voir docs/rules-deviations.md). Ignorée pour un personnage.
@export var armor_class: int = 10
## Vitesse en pieds, comme dans le SRD (30 ft = 9 m = 6 cases).
@export var speed_feet: int = 30
@export var proficiency_bonus: int = 2
@export var initiative_bonus: int = 0
@export var weapons: Array[WeaponDef] = []
## Nombre d'exemplaires des armes qu'on peut épuiser (javelots), par id.
## Une arme absente de ce dictionnaire compte pour un exemplaire.
@export var weapon_quantities: Dictionary[StringName, int] = {}
## Armes en main au début d'un combat (deux mains au plus). Vide : la
## première arme de la liste.
@export var held_at_start: Array[WeaponDef] = []

@export_group("Origine et capacités")
## Espèce et historique, pour l'affichage (Humain, Soldat…).
@export var species: String
@export var background: String
@export var level: int = 1
## Style de combat (constante ci-dessus), vide si aucun.
@export var fighting_style: StringName = &""
## Dons (constantes ci-dessus).
@export var feats: Array[StringName] = []
## Armes maîtrisées, par catégorie (constantes ci-dessus) : le bonus de
## maîtrise s'ajoute au jet d'attaque. Les armes de la fiche sont toujours
## maîtrisées (un monstre maîtrise celles de son bloc de statistiques).
@export var weapon_training: Array[StringName] = []
## Armes dont le personnage peut utiliser la maîtrise, par id.
@export var weapon_masteries: Array[StringName] = []
## Utilisations de Second Wind (Guerrier). 0 : pas de Second Wind.
@export var second_wind_uses: int = 0
## Inspiration héroïque au début de la partie (trait Ingénieux de l'Humain).
@export var heroic_inspiration: bool = false
## Traits particuliers (constantes ci-dessus), surtout ceux des monstres.
@export var traits: Array[StringName] = []
## Attaque sournoise du Roublard (« 1d6 » au niveau 1), vide sinon.
@export var sneak_attack_dice: String = ""
## Dés de dégâts ajoutés à une attaque qui a l'avantage (« plus 1d4 dégâts
## si le jet d'attaque avait l'avantage » du Gobelin). Vide si aucun.
@export var advantage_damage_dice: String = ""

@export_group("Compétences et survie")
## Bonus total de compétence, comme dans un bloc de statistiques
## (Discrétion +6). Une compétence absente vaut le modificateur de sa
## caractéristique.
@export var skill_bonuses: Dictionary[StringName, int] = {}
## Compétences maîtrisées (historique, classe, espèce, dons) : on peut
## aider un allié avec elles (action Aider). Leur bonus est dans
## `skill_bonuses`.
@export var skill_proficiencies: Array[StringName] = []
## Jets de sauvegarde maîtrisés (maîtrise de classe : Force et Constitution
## pour le Guerrier, Dextérité et Intelligence pour le Roublard). Un
## gobelin n'en a aucun.
@export var saving_throws: Array[Abilities.Ability] = []
## Monstre : meurt dès qu'il tombe à 0 PV (SRD « Monster Death »). Un
## personnage, lui, perd connaissance et fait des jets contre la mort.
@export var is_monster: bool = false


func ability_score(ability: Abilities.Ability) -> int:
	match ability:
		Abilities.Ability.STRENGTH:
			return strength
		Abilities.Ability.DEXTERITY:
			return dexterity
		Abilities.Ability.CONSTITUTION:
			return constitution
		Abilities.Ability.INTELLIGENCE:
			return intelligence
		Abilities.Ability.WISDOM:
			return wisdom
		_:
			return charisma


func has_feat(feat: StringName) -> bool:
	return feats.has(feat)


func has_trait(trait_id: StringName) -> bool:
	return traits.has(trait_id)


func is_skill_proficient(skill: StringName) -> bool:
	return skill_proficiencies.has(skill)


## Bonus d'un test de compétence (d20 + ce bonus).
func skill_bonus(skill: StringName) -> int:
	assert(SKILL_ABILITIES.has(skill), "Compétence inconnue : %s" % skill)
	return skill_bonuses.get(skill, Abilities.modifier(ability_score(SKILL_ABILITIES[skill])))


## Bonus d'un jet de sauvegarde : modificateur de la caractéristique, plus
## la maîtrise si ce jet est maîtrisé.
func saving_throw_bonus(ability: Abilities.Ability) -> int:
	var bonus := Abilities.modifier(ability_score(ability))
	if saving_throws.has(ability):
		bonus += proficiency_bonus
	return bonus


## Armes en main au début d'un combat : `held_at_start`, sinon la première
## arme de la fiche.
func starting_hands() -> Array[WeaponDef]:
	if not held_at_start.is_empty():
		return held_at_start
	var first: Array[WeaponDef] = []
	if not weapons.is_empty():
		first.append(weapons[0])
	return first


## Arme de la fiche portant cet identifiant, ou `null`.
func weapon_by_id(weapon_id: StringName) -> WeaponDef:
	for weapon in weapons:
		if weapon.id == weapon_id:
			return weapon
	return null


## Ajoute-t-il son bonus de maîtrise aux attaques avec cette arme ? (SRD
## « Anyone can wield a weapon, but you must have proficiency with it to
## add your Proficiency Bonus to an attack roll you make with it. »)
func is_proficient(weapon: WeaponDef) -> bool:
	if weapon.is_unarmed() or weapon_by_id(weapon.id) != null:
		return true
	match weapon.category:
		WeaponDef.Category.SIMPLE:
			return weapon_training.has(SIMPLE_WEAPONS)
		WeaponDef.Category.MARTIAL:
			if weapon_training.has(MARTIAL_WEAPONS):
				return true
			return (
				weapon_training.has(MARTIAL_FINESSE_OR_LIGHT)
				and (weapon.has_property(WeaponDef.FINESSE) or weapon.has_property(WeaponDef.LIGHT))
			)
	return false


## Le personnage peut-il utiliser la maîtrise de cette arme ?
func masters(weapon: WeaponDef) -> bool:
	return not weapon.mastery.is_empty() and weapon_masteries.has(weapon.id)
