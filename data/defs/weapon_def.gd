## Définition d'une arme, éditable dans l'inspecteur et sauvegardée en .tres.
## Un objet (ItemDef) avec lequel on attaque.
class_name WeaponDef
extends ItemDef

## Arme de corps à corps (épée, javelot…) ou arme à distance (arc…). Un
## javelot reste une arme de corps à corps : il peut aussi être lancé grâce à
## sa propriété Lancer.
enum Kind { MELEE, RANGED }
## Catégorie du SRD (« Simple » ou « Martial ») : elle dit qui maîtrise
## l'arme (CharacterDef.weapon_training).
enum Category { SIMPLE, MARTIAL }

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
## Chargement : un seul projectile par action, action bonus ou réaction.
## Sans effet tant qu'une action ne donne qu'une attaque (la 2.0 s'arrête au
## niveau 2, avant l'Attaque supplémentaire).
const LOADING := &"loading"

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

## Identifiant de la frappe à mains nues (SRD « Unarmed Strike ») : coup de
## poing, de pied, de tête. Ce n'est pas une arme, mais elle se joue comme
## une attaque au corps à corps : Force + maîtrise au jet, 1 + Force en
## dégâts contondants, allonge 5 ft. Toute créature peut la faire.
const UNARMED_STRIKE := &"unarmed_strike"
## Sa fiche (nom affiché, type de dégâts) : du contenu comme les autres, hors
## de data/weapons/ pour ne jamais être ramassée ni rangée.
const UNARMED_STRIKE_FILE := "res://data/unarmed_strike.tres"

# Note GDScript : une variable `static` est partagée par toute la classe
# (comme une variable de classe Ruby `@@x`). La frappe à mains nues n'existe
# qu'en un exemplaire, chargé au premier appel.
static var _unarmed: WeaponDef

@export var kind: Kind = Kind.MELEE
@export var category: Category = Category.SIMPLE
## Dés de dégâts sans modificateur, par exemple "2d6".
@export var damage_dice: String = "1d4"
## Dés de la propriété Polyvalente, maniée à deux mains au corps à corps
## (« 1d10 » pour l'épée longue), vide sinon (voir WeaponDamage).
@export var versatile_damage_dice: String = ""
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
## Bonus d'une arme magique (SRD « Weapon, +1, +2, or +3 ») : il s'ajoute à
## ses jets d'attaque et de dégâts. 0 pour une arme ordinaire.
@export var magic_bonus: int = 0
## Maîtrise de l'arme, utilisable seulement par qui la maîtrise
## (CharacterDef.weapon_masteries). Vide si aucune.
@export var mastery: StringName = &""
## Condition infligée sur une touche (une morsure venimeuse : Effect.POISONED),
## vide si aucune ; la cible l'évite par un jet de sauvegarde (voir
## Conditions.on_hit).
@export var on_hit_condition: StringName = &""
@export var on_hit_save_ability: Abilities.Ability = Abilities.Ability.CONSTITUTION
@export var on_hit_save_dc: int = 10

## Arme naturelle d'un monstre (une morsure) : elle fait partie de son
## corps. Elle ne se tient pas en main, ne tombe pas et ne se ramasse pas ;
## sa fiche vit dans data/natural_weapons/, hors des objets du jeu.
@export var natural: bool = false

## Sort dont cette arme joue le jet d'attaque (SpellDef.as_weapon), `null`
## pour une vraie arme.
var spell: SpellDef


func has_property(property: StringName) -> bool:
	return properties.has(property)


## Peut-on attaquer à distance avec cette arme (tir ou lancer) ?
func has_range() -> bool:
	return kind == Kind.RANGED or has_property(THROWN)


# --- Frappe à mains nues -------------------------------------------------------


## La frappe à mains nues, la même pour tous.
static func unarmed_strike() -> WeaponDef:
	# Note Godot : `load` et non `preload`, que le script ne peut pas faire
	# d'un fichier qui l'utilise lui-même.
	if _unarmed == null:
		_unarmed = load(UNARMED_STRIKE_FILE) as WeaponDef
	return _unarmed


func is_unarmed() -> bool:
	return id == UNARMED_STRIKE


## Dés de dégâts, sans modificateur de caractéristique. La frappe à mains
## nues n'a pas de dé : 1 dégât, auquel s'ajoute la Force.
func base_damage() -> DiceExpression:
	if is_unarmed():
		return DiceExpression.new(0, 4, 1)
	return DiceExpression.parse(damage_dice)
