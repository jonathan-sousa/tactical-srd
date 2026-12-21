## Effet temporaire sur un combattant : esquive, désengagement…
##
## Le SRD donne à chaque effet une durée liée au tour d'un combattant
## précis (« jusqu'au début de ton prochain tour », « pour le reste du tour
## en cours »). `source` est ce combattant, `expiry` le moment où l'effet
## prend fin. CombatState retire les effets échus à chaque changement de tour.
##
## Les effets sont rangés dans CombatState, pas dans Combatant : un effet
## sur soi-même (Esquiver) créerait sinon un cycle combattant → effet →
## combattant, que le comptage de références de Godot ne libère jamais.
class_name Effect
extends RefCounted

enum Expiry {
	## Au début du prochain tour de `source`.
	START_OF_SOURCE_TURN,
	## À la fin du tour en cours de `source`.
	END_OF_SOURCE_TURN,
	## À la fin du prochain tour de `source` : à la fin du tour en cours,
	## l'effet passe à END_OF_SOURCE_TURN.
	END_OF_SOURCE_NEXT_TURN,
	## Jamais d'elle-même : une règle la retire (trouvé, relevé…).
	UNTIL_REMOVED,
	## Au début du tour de `source` au round `value` : une durée comptée en
	## rounds (une minute : 10 rounds).
	ROUND_REACHED,
}

## Action Esquiver : les attaques contre ce combattant ont le désavantage
## s'il voit l'attaquant, jusqu'au début de son prochain tour.
const DODGING := &"dodging"
## Action Se désengager : ses déplacements ne provoquent pas d'attaque
## d'opportunité pour le reste du tour.
const DISENGAGED := &"disengaged"
## Maîtrise Sap : désavantage à sa prochaine attaque, avant le début du
## prochain tour de celui qui l'a touché.
const SAPPED := &"sapped"
## Maîtrise Slow : vitesse réduite de 10 ft jusqu'au début du prochain tour
## de celui qui l'a touché. Ne se cumule pas.
const SLOWED := &"slowed"
## Action Se cacher réussie : condition Invisible tant qu'on reste caché.
## `value` garde le total du jet de Discrétion, le DD pour le trouver.
const HIDDEN := &"hidden"
## Condition À terre (Prone) : ramper ou se relever, attaques affectées.
const PRONE := &"prone"
## Maîtrise Vex : `source` a l'avantage à sa prochaine attaque contre ce
## combattant, avant la fin de son prochain tour.
const VEXED := &"vexed"
## Action Aider : distrait par `source`. La prochaine attaque d'un allié de
## `source` contre ce combattant a l'avantage, jusqu'au début du prochain
## tour de `source`.
const HELPED := &"helped"
## Action Aider, aide à un test : avantage au prochain test de compétence
## `skill`, avant le début du prochain tour de `source`, l'aidant.
const ASSISTED := &"assisted"
## Concentration : garde un sort préparé (action Préparer avec Magie),
## jusqu'au début de son prochain tour. Voir Concentration.
const CONCENTRATING := &"concentrating"
## Condition Agrippé (Grappled) : vitesse 0, désavantage aux attaques
## contre un autre que `source`, son agrippeur, qui peut le traîner.
## `value` garde le DD pour se libérer.
const GRAPPLED := &"grappled"
## Poigne électrique : pas d'attaque d'opportunité jusqu'au début de son
## prochain tour (`source` est la cible elle-même).
const SHOCKED := &"shocked"
## Action Préparer : une action est prête, jusqu'au début de son prochain
## tour (le détail est dans Ready.readied_plan).
const READIED := &"readied"
## Bouclier : +5 à la CA (ShieldSpell) et aucun dégât de Projectile
## magique, jusqu'au début de son prochain tour (`source` est le lanceur).
const SHIELDED := &"shielded"
## Éclair traçant : la prochaine attaque contre ce combattant a l'avantage,
## qui que soit l'attaquant, avant la fin du prochain tour de `source`, le
## lanceur.
const GUIDED := &"guided"
## Sorcellerie innée : avantage aux attaques de sort de ce combattant et +1
## au DD de ses sorts, pendant une minute (`value` : le round où elle prend
## fin, au début de son tour).
const INNATE_SORCERY := &"innate_sorcery"
## Condition Empoisonné (Poisoned) : désavantage à ses attaques et à ses
## tests de caractéristique. Voir Conditions.
const POISONED := &"poisoned"
## Condition Charmé (Charmed) : ne peut ni attaquer `source`, le charmeur,
## ni le viser d'un sort.
const CHARMED := &"charmed"
## Condition Effrayé (Frightened) : désavantage à ses attaques et à ses
## tests tant que `source`, la source de sa peur, est en vue ; ne s'en
## approche pas.
const FRIGHTENED := &"frightened"
## Bénédiction : +1d4 à ses jets d'attaque et de sauvegarde, tant que dure
## la Concentration de `source`, le lanceur (voir BlessSpell).
const BLESSED := &"blessed"
## Bouclier de la foi : +2 à la CA (ArmorClass), tant que dure la
## Concentration de `source`, le lanceur (voir EffectSpells).
const SHIELD_OF_FAITH := &"shield_of_faith"
## Sommeil, sauvegarde ratée (condition Incapacitated) : ni action, ni
## action bonus, ni réaction, jusqu'à la fin de son prochain tour, où il
## refait sa sauvegarde (SleepSpell). La source est le lanceur.
const DROWSY := &"drowsy"
## Sommeil, seconde sauvegarde ratée (condition Unconscious) : endormi,
## Combatant.asleep, jusqu'à la fin du sort. La source est le lanceur.
const ASLEEP := &"asleep"
## Renvoi des morts-vivants, sauvegarde ratée (condition Incapacitated, avec
## Effrayé) : ni action, ni action bonus, ni réaction ; il fuit `source`, le
## Clerc, pendant une minute (TurnUndeadAction).
const TURNED := &"turned"
## Immobilisation de personne, sauvegarde ratée (condition Paralyzed) :
## Combatant.paralyzed, tant que dure la Concentration du lanceur ou
## jusqu'à ce qu'il réussisse la sauvegarde refaite à la fin de chacun de
## ses tours (SaveSpells). La source est le lanceur.
const PARALYZED := &"paralyzed"
## Injonction, sauvegarde ratée : au début de son prochain tour, la cible
## se jette à plat ventre (condition Prone) et son tour finit aussitôt
## (SaveSpells.start_turn). La source est le lanceur.
const COMMANDED := &"commanded"

var id: StringName
## Combattant qui subit l'effet.
var target: Combatant
## Combattant dont le tour fixe la fin de l'effet.
var source: Combatant
var expiry: Expiry
## Valeur propre à l'effet (DD d'une cachette ou d'une prise), 0 sinon.
var value: int
## Compétence concernée (aide à un test), vide sinon.
var skill: StringName = &""
## Sort tenu par la Concentration (CONCENTRATING), hors action préparée ;
## `null` sinon.
var spell: SpellDef = null


func _init(p_id: StringName, p_target: Combatant, p_source: Combatant, p_expiry: Expiry, p_value: int = 0) -> void:
	id = p_id
	target = p_target
	source = p_source
	expiry = p_expiry
	value = p_value
