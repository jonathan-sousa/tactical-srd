## Un sort, avec ses paramètres du SRD. Deux formes jouées :
## - des fléchettes qui frappent sans jet d'attaque (Projectile magique,
##   SRD « Magic Missile », voir MagicMissile) ;
## - un jet d'attaque de sort contre une créature (Trait de feu, Rayon de
##   givre, Poigne électrique), joué comme une attaque d'arme (voir
##   `as_weapon` et SpellAttacks) ;
## - une zone d'effet où chaque créature fait un jet de sauvegarde (Mains
##   brûlantes, Vague tonnante, voir AreaSpells) ;
## - des soins sur une créature (Soins, Mot de guérison, Épargner les
##   mourants, voir HealingSpells) ;
## - un jet de sauvegarde d'une créature visée (Flamme sacrée, voir
##   SaveSpells), qui peut poser un effet au lieu de dégâts (Immobilisation
##   de personne).
## Un sort d'une autre forme apportera ses champs et ses règles.
class_name SpellDef
extends Resource

## Jet d'attaque de sort (SRD « Attack Rolls ») : aucun (fléchettes), au
## corps à corps ou à distance.
enum Attack { NONE, MELEE, RANGED }
## Temps d'incantation (SRD « Casting Time ») : une action (l'action
## Magie), une action bonus (Mot de guérison), ou une réaction à un
## déclencheur (Bouclier, voir ShieldSpell).
enum CastingTime { ACTION, BONUS_ACTION, REACTION }

## Identifiant stable (le nom du fichier dans `res://data/spells`).
@export var id: StringName
@export var display_name: String
## Composantes (SRD « Components »), quand on le lance soi-même : verbale,
## on prononce des mots (on sort de sa cachette) ; somatique, il faut une
## main libre. Lancé depuis un objet, un sort n'en demande aucune.
@export var verbal: bool = true
@export var somatic: bool = true
## Niveau du sort (1 : lancé avec un emplacement de niveau 1). 0 : un sort
## mineur (SRD « Cantrips »), lancé à volonté, sans emplacement.
@export var level: int = 1
@export var casting_time: CastingTime = CastingTime.ACTION
## Portée en pieds : chaque cible doit être vue et à cette distance (5 pour
## un sort de contact).
@export var range_feet: int = 120
@export var attack: Attack = Attack.NONE
## Fléchettes au niveau du sort, et fléchettes de plus par niveau au-dessus
## (SRD « Using a Higher-Level Spell Slot »).
@export var darts: int = 3
@export var darts_per_level: int = 1
## Dégâts d'une fléchette ou d'une touche, par exemple "1d4+1" ; doublés au
## critique pour un jet d'attaque.
@export var damage_dice: String = "1d4+1"
@export var damage_type: DamageType.Type = DamageType.Type.FORCE
## Effet sur la créature touchée par un jet d'attaque (Effect.SLOWED,
## Effect.SHOCKED), vide s'il n'y en a pas. Sa durée est une règle de
## SpellAttacks.
@export var effect_on_hit: StringName = &""
## Zone d'effet (SRD « Areas of Effect ») : sa forme et sa taille en pieds
## (le rayon d'une sphère) ; 0 pour un sort sans zone. Un cône et un cube
## partent du lanceur ; une sphère est centrée sur un point à portée.
@export var area_shape: Area.Shape = Area.Shape.CONE
@export var area_feet: int = 0
## Sauvegarde des créatures dans la zone, contre le DD des sorts du lanceur
## (SpellcastingFeature.save_dc) : un échec, tous les dégâts ; une réussite,
## la moitié.
@export var save_ability: Abilities.Ability = Abilities.Ability.DEXTERITY
## Une créature visée fait la sauvegarde `save_ability` (Flamme sacrée,
## voir SaveSpells), sans jet d'attaque ni zone.
@export var targeted: bool = false
## Effet posé par un sort visé sur une sauvegarde ratée, à la place de
## dégâts (Immobilisation de personne : Effect.PARALYZED, voir SaveSpells) ;
## vide pour un autre.
@export var save_effect: StringName = &""
## Le seul type de créature que le sort peut viser (Immobilisation de
## personne : CharacterDef.HUMANOID) ; vide pour tous.
@export var target_creature_type: StringName = &""
## Poussée en pieds, en s'éloignant du lanceur, d'une créature qui rate sa
## sauvegarde (Vague tonnante) ; 0 pour aucune.
@export var push_feet: int = 0
## Soins (Soins, Mot de guérison) : la cible regagne ces dés de PV, plus le
## modificateur de caractéristique d'incantation du lanceur ; vide pour un
## sort qui ne soigne pas.
@export var healing_dice: String = ""
## Épargner les mourants : la cible, mourante, devient stable.
@export var stabilizes: bool = false
## Effet posé sur chaque créature visée, distinctes, tant que dure la
## Concentration du lanceur (Bénédiction : Effect.BLESSED, voir BlessSpell) ;
## vide pour un autre sort. Le nombre de cibles est celui des fléchettes.
@export var target_effect: StringName = &""
## Effet posé par un sort de zone sur une sauvegarde ratée, à la place de
## dégâts (Sommeil : Effect.DROWSY, voir SleepSpell) ; vide pour un autre.
@export var area_effect: StringName = &""
## Durée de la Concentration en rounds (une minute : 10), 0 pour un sort
## sans Concentration.
@export var concentration_rounds: int = 0


## Fléchettes du sort lancé à ce niveau.
func darts_at(cast_level: int) -> int:
	return darts + (cast_level - level) * darts_per_level


func is_cantrip() -> bool:
	return level == 0


func has_attack_roll() -> bool:
	return attack != Attack.NONE


func has_area() -> bool:
	return area_feet > 0


## Un sort de zone qui endort au lieu de blesser (voir SleepSpell).
func has_area_effect() -> bool:
	return has_area() and not area_effect.is_empty()


## Une créature visée fait une sauvegarde (voir SaveSpells).
func has_target_save() -> bool:
	return targeted and not has_attack_roll() and not has_area()


## Un sort qui pose un effet sur ses cibles (voir BlessSpell).
func has_target_effect() -> bool:
	return not target_effect.is_empty()


## Un sort qui rend des PV ou stabilise (voir HealingSpells) : une seule
## cible, sans jet.
func is_healing() -> bool:
	return not healing_dice.is_empty() or stabilizes


## Le jet d'attaque de sort se joue comme une attaque d'arme (même jet,
## mêmes avantages et désavantages, même critique) : une arme sans
## propriété ni maîtrise, à la portée du sort, qui sait de quel sort elle
## vient (WeaponDef.spell). Le bonus d'attaque et les dégâts suivent les
## règles des sorts (Combatant.attack_bonus_parts, damage_modifier) ; les
## capacités qui demandent une arme ne s'y appliquent pas (Features).
## Une arme neuve à chaque appel : la garder ici ferait un cycle sort → arme
## → sort, que le comptage de références de Godot ne libère jamais.
func as_weapon() -> WeaponDef:
	assert(has_attack_roll(), "%s n'a pas de jet d'attaque" % id)
	var weapon := WeaponDef.new()
	weapon.id = id
	weapon.display_name = display_name
	weapon.damage_dice = damage_dice
	weapon.damage_type = damage_type
	weapon.spell = self
	if attack == Attack.RANGED:
		weapon.kind = WeaponDef.Kind.RANGED
		weapon.range_normal_feet = range_feet
		weapon.range_long_feet = range_feet
	else:
		weapon.kind = WeaponDef.Kind.MELEE
		weapon.reach_feet = range_feet
	return weapon
