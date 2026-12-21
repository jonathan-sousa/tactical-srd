## Une capacité d'une fiche : style de combat, don, trait d'espèce ou de
## monstre, capacité de classe (SRD « Class Features », « Feats »,
## « Species Traits »). Une entité de contenu, écrite dans
## `data/features/*.tres` : son nom et sa description sont des données.
##
## Une capacité qui agit sur le jeu a son propre script, qui hérite de
## celui-ci et redéfinit ses accroches (méthodes ci-dessous) ; ses
## paramètres (des dés, par exemple) sont des champs de ce script. Le moteur
## pose ses questions à toutes les capacités d'un combattant par Features.
##
## Une accroche est une question pure : elle rend une valeur ou une
## nouvelle décision (PendingDecision), ne lance aucun dé, n'écrit aucun
## état et ne garde rien. Par défaut, elle répond « rien de spécial ».
##
## Partagée par toutes les fiches qui l'ont, elle n'a pas d'état : ce qui
## change en combat (utilisations restantes, tour du dernier usage) vit dans
## `Combatant`.
class_name Feature
extends Resource

## Style de combat du Guerrier : les 1 et 2 des dés de dégâts d'une arme de
## corps à corps tenue à deux mains comptent comme des 3.
const GREAT_WEAPON_FIGHTING := &"great_weapon_fighting"
## Don d'origine (historique Soldat) : une fois par tour, lancer deux fois
## les dés de dégâts de l'arme et garder l'un des deux résultats.
const SAVAGE_ATTACKER := &"savage_attacker"
## Don d'origine (Versatile de l'Humain) : trois compétences maîtrisées en
## plus (comptées dans `CharacterDef.skill_bonuses`).
const SKILLED := &"skilled"
## Guerrier : action bonus, regagne des PV (SecondWindFeature).
const SECOND_WIND := &"second_wind"
## Trait Ingénieux de l'Humain : l'Inspiration héroïque, une relance.
const HEROIC_INSPIRATION := &"heroic_inspiration"
## Don d'origine (historique Criminel) : maîtrise ajoutée à l'initiative
## (comptée dans `CharacterDef.initiative_bonus`), et échange d'initiative
## avec un allié juste après le jet.
const ALERT := &"alert"
## Trait du Halfelin : un 1 sur le d20 d'un test d20 est relancé, et le
## nouveau jet s'impose.
const HALFLING_LUCK := &"halfling_luck"
## Trait du Halfelin : peut se cacher derrière une créature d'au moins une
## taille de plus que lui.
const NATURALLY_STEALTHY := &"naturally_stealthy"
## Roublard : dégâts en plus, une fois par tour (SneakAttackFeature).
const SNEAK_ATTACK := &"sneak_attack"
## Trait du Gobelin : se désengager ou se cacher par une action bonus.
const NIMBLE_ESCAPE := &"nimble_escape"
## Gobelin guerrier : dégâts en plus quand l'attaque a l'avantage
## (AdvantageDamageFeature).
const ADVANTAGE_DAMAGE := &"advantage_damage"
## Incantation (SpellcastingFeature) : sorts préparés et emplacements de
## sort, dépensés par CastSpellAction.
const SPELLCASTING := &"spellcasting"
## Style de combat du Guerrier : le modificateur s'ajoute aux dégâts de
## l'attaque de la main libre (TwoWeaponFightingFeature).
const TWO_WEAPON_FIGHTING := &"two_weapon_fighting"
## Trait du Gnome : avantage aux jets de sauvegarde d'Intelligence, de
## Sagesse et de Charisme (SavingThrowAdvantageFeature).
const GNOMISH_CUNNING := &"gnomish_cunning"
## Don d'origine (historiques Acolyte et Sage), un par liste de sorts : deux
## sorts mineurs et un sort de niveau 1, lancé une fois sans emplacement
## entre deux repos longs (MagicInitiateFeature).
const MAGIC_INITIATE_CLERIC := &"magic_initiate_cleric"
const MAGIC_INITIATE_WIZARD := &"magic_initiate_wizard"
## Trait du Nain : +1 PV maximum par niveau (compté dans
## `CharacterDef.max_hp`).
const DWARVEN_TOUGHNESS := &"dwarven_toughness"
## Trait du Nain : résistance aux dégâts de poison (comptée dans
## `CharacterDef.damage_resistances`).
const DWARVEN_RESILIENCE := &"dwarven_resilience"
## Fey Ancestry (Elfe) : avantage aux sauvegardes contre l'état Charmé.
const FEY_ANCESTRY := &"fey_ancestry"
## Trait de l'Elfe : une compétence maîtrisée en plus, Perception ici
## (comptée dans `CharacterDef.skill_bonuses`).
const KEEN_SENSES := &"keen_senses"
## Ensorceleur niveau 1 : action bonus, une minute d'avantage aux attaques
## de sort et +1 au DD des sorts (InnateSorceryAction).
const INNATE_SORCERY := &"innate_sorcery"
## Trait du Tough (chef des racoleurs) : avantage à une attaque si un de
## ses alliés, debout, est à 5 ft de la cible.
const PACK_TACTICS := &"pack_tactics"
## Guerrier niveau 2 : une action de plus pendant son tour, sauf l'action
## Magie, une fois entre deux repos (ActionSurgeAction).
const ACTION_SURGE := &"action_surge"
## Guerrier niveau 2 : un test de caractéristique raté gagne 1d10, pour une
## utilisation de Second souffle, dépensée seulement si le test réussit
## alors (TacticalMindFeature).
const TACTICAL_MIND := &"tactical_mind"
## Roublard niveau 2 : Foncer, se désengager ou se cacher par une action
## bonus (BonusActionsFeature).
const CUNNING_ACTION := &"cunning_action"
## Clerc niveau 2 : deux utilisations, un repos court en rend une ; l'effet
## Étincelle divine (DivineSparkAction).
const CHANNEL_DIVINITY := &"channel_divinity"
## Ensorceleur niveau 2 : les points de sorcellerie, ses utilisations ;
## un repos long les rend (CreateSpellSlotAction, ConvertSpellSlotAction).
const FONT_OF_MAGIC := &"font_of_magic"
## Ensorceleur niveau 2 : les options de Métamagie (MetamagicFeature),
## payées en points de sorcellerie.
const METAMAGIC := &"metamagic"

## Identifiant stable, écrit dans la sauvegarde (utilisations restantes) ; une
## règle qui cherche une capacité précise le nomme par les constantes ci-dessus.
@export var id: StringName
@export var display_name: String
## Nom court, pour le journal (« Nimble Escape ») ; vide : `display_name`.
@export var short_name: String
## Ce qu'elle fait, en une phrase, pour la fiche du combattant.
@export var description: String
## Utilisations entre deux repos, 0 si elle n'en compte pas (Second
## souffle : 2 au niveau 1). Au niveau du personnage : `uses_at`.
@export var uses: int = 0
## Utilisations rendues par un repos court (ShortRest), 0 si aucune.
@export var short_rest_regain: int = 0
## Ne sert qu'une fois par tour (Savage Attacker, Attaque sournoise) :
## Features ne la consulte plus une fois servie, et le moteur note le tour
## où elle sert (Combatant.turn_uses).
@export var once_per_turn: bool = false


## Utilisations entre deux repos pour un personnage de ce niveau : `uses`,
## sauf pour une capacité dont le compte suit le niveau (les emplacements de
## sort, SpellcastingFeature).
func uses_at(_level: int) -> int:
	return uses


## Plus petite valeur que compte un dé de dégâts de cette arme (1 : aucun
## effet). `ranged` : attaque à distance.
func weapon_die_floor(_attacker: Combatant, _weapon: WeaponDef, _ranged: bool) -> int:
	return 1


## Lance-t-il deux fois les dés de dégâts de cette arme, pour garder l'un
## des deux jets ?
func rolls_weapon_damage_twice(_state: CombatState, _attacker: Combatant, _weapon: WeaponDef) -> bool:
	return false


## Dés de dégâts que cette capacité ajoute à une touche, avant le doublement
## du critique, ou `null`. `mode` : avantage ou désavantage du jet
## d'attaque.
func extra_damage_dice(
	_state: CombatState, _attacker: Combatant, _target: Combatant, _weapon: WeaponDef, _mode: Dice.RollMode
) -> DiceExpression:
	return null


## Permet-elle de prendre cette action (StandardAction.DISENGAGE,
## HideAction.ID…) par une action bonus ?
func allows_bonus_action(_action_id: StringName) -> bool:
	return false


## Cache-t-elle `hider` aux yeux de `observer`, s'il était en `cell`, alors
## que la ligne de vue est dégagée ?
func conceals(_state: CombatState, _hider: Combatant, _observer: Combatant, _cell: Vector2i) -> bool:
	return false


## Décision à prendre sur le d20 de `test`, juste après le jet, avant
## qu'il ne compte (Chance du Halfelin sur un 1), ou `null`.
func d20_decision(_state: CombatState, _test: D20Test) -> PendingDecision:
	return null


## Décision que `owner` peut prendre juste après le jet d'initiative
## (Alert : échanger son initiative avec un allié), ou `null`.
func initiative_decision(_state: CombatState, _owner: Combatant) -> PendingDecision:
	return null


## Ajoute-t-elle le modificateur de caractéristique aux dégâts de l'attaque
## de la main libre ?
func adds_off_hand_modifier() -> bool:
	return false


## Donne-t-elle l'avantage aux jets de sauvegarde de cette caractéristique ?
func grants_saving_throw_advantage(_ability: Abilities.Ability) -> bool:
	return false


## Donne-t-elle l'avantage aux jets de sauvegarde qui évitent cette condition
## (Effect.POISONED…) ?
func grants_condition_save_advantage(_condition: StringName) -> bool:
	return false
