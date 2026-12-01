## Définition d'une arme, éditable dans l'inspecteur et sauvegardée en .tres.
##
## Note Godot : une Resource est un objet de données sérialisable, un peu
## comme un modèle ActiveRecord sans base de données : ses champs `@export`
## apparaissent dans l'éditeur et sont écrits dans un fichier .tres.
## Ce n'est pas un Node : on peut la créer et la tester sans aucune scène.
class_name WeaponDef
extends Resource

## Arme de corps à corps (épée, javelot…) ou arme à distance (arc…). Un
## javelot reste une arme de corps à corps : il peut aussi être lancé grâce à
## sa propriété Lancer. ITEM : un objet tenu en main qui n'est pas une arme
## (la Baguette de projectiles magiques) ; il se sort, se range, tombe et se
## ramasse comme une arme, mais ne sert pas à attaquer.
enum Kind { MELEE, RANGED, ITEM }
## Catégorie du SRD (« Simple » ou « Martial ») : elle dit qui maîtrise
## l'arme (CharacterDef.weapon_training).
enum Category { SIMPLE, MARTIAL }

## Dossier des armes du jeu : `<id>.tres` (convention de DataRegistry).
const DATA_FOLDER := "res://data/weapons"

# Propriétés d'arme du SRD 5.2.1 utilisées par le jeu.
const FINESSE := &"finesse"
const HEAVY := &"heavy"
## Score de Force (corps à corps) ou de Dextérité (distance) pour manier une
## arme Lourde sans désavantage.
const HEAVY_MINIMUM_SCORE := 13
const LIGHT := &"light"
const THROWN := &"thrown"
const TWO_HANDED := &"two_handed"
const VERSATILE := &"versatile"
const AMMUNITION := &"ammunition"

# Maîtrises d'arme (Weapon Mastery) du SRD 5.2.1.
## Écorchure : un échec inflige quand même le modificateur de caractéristique.
const GRAZE := &"graze"
## Sape : la cible touchée a le désavantage à sa prochaine attaque.
const SAP := &"sap"
## Ralentissement : la cible touchée perd 10 ft de vitesse.
const SLOW := &"slow"
## Coup double : attaque de l'arme Légère en plus, dans l'action Attaque.
const NICK := &"nick"
## Ouverture : avantage à la prochaine attaque contre la cible touchée.
const VEX := &"vex"

## Identifiant stable, utilisé par la sauvegarde et le registre de données.
@export var id: StringName
@export var display_name: String
## Nom court pour les boutons (« Épée »). Vide : `display_name`.
@export var short_name: String
@export var kind: Kind = Kind.MELEE
@export var category: Category = Category.SIMPLE
## Dés de dégâts sans modificateur, par exemple "2d6".
@export var damage_dice: String = "1d4"
@export var damage_type: DamageType.Type = DamageType.Type.BLUDGEONING
## Caractéristique utilisée pour l'attaque et les dégâts.
@export var ability: Abilities.Ability = Abilities.Ability.STRENGTH
## Allonge en pieds (5 ft = une case).
@export var reach_feet: int = 5
## Portées normale et longue en pieds, pour une arme à distance ou de lancer.
## 0 si l'arme ne se lance pas.
@export var range_normal_feet: int = 0
@export var range_long_feet: int = 0
## Propriétés d'arme (voir les constantes ci-dessus).
@export var properties: Array[StringName] = []
## Maîtrise de l'arme, utilisable seulement par qui la maîtrise
## (CharacterDef.weapon_masteries). Vide si aucune.
@export var mastery: StringName = &""
## Objet magique à charges (ITEM) : charges au départ (7 pour la baguette).
## Elles se comptent dans Combatant.quantities.
@export var charges: int = 0


## Arme du jeu portant cet identifiant (`res://data/weapons/<id>.tres`),
## ou `null`. Sert à relire une arme gardée par un personnage (sauvegarde)
## ou ramassée (enregistrement d'un combat). L'identifiant vient d'un
## fichier : on n'accepte que des lettres minuscules, chiffres et `_`, pour
## ne jamais sortir du dossier, et on ne charge que depuis `res://`.
static func find(weapon_id: StringName) -> WeaponDef:
	var text := String(weapon_id)
	if text.is_empty():
		return null
	for character in text:
		if (
			not (character >= "a" and character <= "z")
			and not (character >= "0" and character <= "9")
			and character != "_"
		):
			return null
	var path := DATA_FOLDER.path_join(text + ".tres")
	if not ResourceLoader.exists(path):
		return null
	var weapon := ResourceLoader.load(path) as WeaponDef
	return weapon if weapon != null and weapon.id == weapon_id else null


## Une arme, avec laquelle on attaque (pas un objet comme la baguette) ?
func is_weapon() -> bool:
	return kind != Kind.ITEM


func has_property(property: StringName) -> bool:
	return properties.has(property)


## Peut-on attaquer à distance avec cette arme (tir ou lancer) ?
func has_range() -> bool:
	return kind == Kind.RANGED or has_property(THROWN)


# --- Frappe à mains nues -------------------------------------------------------

## Identifiant de la frappe à mains nues (SRD « Unarmed Strike ») : coup de
## poing, de pied, de tête. Ce n'est pas une arme, mais elle se joue comme
## une attaque au corps à corps : Force + maîtrise au jet, 1 + Force en
## dégâts contondants, allonge 5 ft. Toute créature peut la faire.
const UNARMED_STRIKE := &"unarmed_strike"

# Note GDScript : une variable `static` est partagée par toute la classe
# (comme une variable de classe Ruby `@@x`). La frappe à mains nues n'existe
# qu'en un exemplaire, créé au premier appel.
static var _unarmed: WeaponDef


## La frappe à mains nues, la même pour tous.
static func unarmed_strike() -> WeaponDef:
	if _unarmed == null:
		_unarmed = WeaponDef.new()
		_unarmed.id = UNARMED_STRIKE
		_unarmed.display_name = "Mains nues"
		_unarmed.short_name = "Mains nues"
		_unarmed.damage_dice = ""
		_unarmed.damage_type = DamageType.Type.BLUDGEONING
		_unarmed.ability = Abilities.Ability.STRENGTH
	return _unarmed


func is_unarmed() -> bool:
	return id == UNARMED_STRIKE


## Dés de dégâts, sans modificateur de caractéristique. La frappe à mains
## nues n'a pas de dé : 1 dégât, auquel s'ajoute la Force.
func base_damage() -> DiceExpression:
	if is_unarmed():
		return DiceExpression.new(0, 4, 1)
	return DiceExpression.parse(damage_dice)
