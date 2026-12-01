# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
# Exemption temporaire (plan qualité 1.7.2) : à retirer au découpage de Q3.
# gdlint: disable=max-file-lines
## Tous les textes affichés par l'interface de combat, au même endroit pour
## faciliter une traduction plus tard. Le moteur ne produit que des codes et
## des nombres ; c'est ici qu'ils deviennent des phrases.
class_name Texts
extends RefCounted

const END_TURN := "Fin de tour"
## Titre du bandeau du dernier jet, au-dessus du journal.
const LAST_ROLL_TITLE := "Dernier jet"
## Touche de « Fin de tour », dans son badge.
const END_TURN_KEY := "Espace"
## Touche de retour d'une question dans la barre, dans son badge.
const ESCAPE_KEY := "Échap"
const CHOICE_CANCEL := "Annuler"
const CHOICE_BACK := "Retour"
const HIT_POINTS := "PV"
const ARMOR_CLASS := "CA"
const MOVEMENT := "Déplacement"
const SECOND_WIND := "Second souffle"
const HEROIC_INSPIRATION := "Inspiration héroïque"
const SNEAK_ATTACK := "Attaque sournoise"
const LUCK_NOTE := " (Chance : 1 relancé)"
const OFF_HAND_HINT := "Main libre (action bonus) : "
const HELP_ARMED_HINT := "Aider : cliquez un ennemi ou un allié mourant au contact, ou un allié en vue (clic ailleurs pour annuler)."
const DEATH_SAVES := "Jets contre la mort"
const UNCONSCIOUS_TURN := "Inconscient : jet contre la mort au début de chaque tour."
const EFFECTS := "Effets"
const YES := "Oui"
const NO := "Non"
const VICTORY := "Victoire"
const DEFEAT := "Défaite"
const REPLAY := "Rejouer"
const ENEMY_TURN := "Tour de l'adversaire…"
const NOTHING_LEFT := "Plus de déplacement ni d'action : terminez le tour (Espace)."
## Aide au survol d'une case libre quand un ennemi est caché.
const BLIND_ATTACK_SHIFT_HINT := "Maj + clic : attaquer cette case à l'aveugle."

# --- Écrans et menus ------------------------------------------------------------

const PRESS_ANY_KEY := "Appuyez sur une touche"
const NEW_GAME := "Nouvelle partie"
const CONTINUE := "Continuer"
const OPTIONS := "Options"
const CREDITS := "Crédits"
const QUIT := "Quitter"
const COMING_SOON := "Bientôt disponible."
const NO_SAVE := "Aucune partie à continuer."
const NEW_GAME_CONFIRM_TITLE := "Nouvelle partie"
const NEW_GAME_CONFIRM := "Commencer une nouvelle partie ?\nLa progression actuelle sera perdue."
const CANCEL := "Annuler"
const PAUSE := "Pause"
const CONTROLS := "Commandes"
const CONTROLS_TITLE := "Commandes du combat"
const RESUME := "Reprendre"
const BACK_TO_MENU := "Retour au menu"
const BACK := "Retour"
const DEFEAT_MESSAGE := "Le Guerrier et Tobin tombent sous les lames gobelines. La route de Pierrefeu s'arrête ici… pour cette fois."
const NARRATOR := "Narrateur"
const RETRY_COMBAT := "Réessayer le combat"
const MAIN_MENU := "Menu principal"
const MASTER_VOLUME := "Volume général"
const MUSIC_VOLUME := "Musique"
const EFFECTS_VOLUME := "Effets"
const FULLSCREEN := "Plein écran"
const SAVE_CORRUPT := "Sauvegarde illisible : impossible de reprendre la partie."
const SAVE_UNKNOWN_VERSION := "Sauvegarde créée par une autre version du jeu : impossible de la charger."
const STORY_COMPLETED := "Histoire terminée. Lancez une nouvelle partie pour la rejouer."
const CREDITS_RULES := "Règles"
const CREDITS_ENGINE := "Moteur"
const CREDITS_ASSETS := "Graphismes et police"
## Ressources graphiques et police : une ligne par pack (voir assets/CREDITS.md).
const CREDITS_ASSETS_LINES: Array[String] = [
	"Tuiles du plateau : Tiny Town, par Kenney (www.kenney.nl), licence CC0.",
	"Pions et portraits : Tiny Dungeon, par Kenney (www.kenney.nl), licence CC0 ; le Gobelin est une tuile recolorée pour ce jeu.",
	"Panneaux et boutons : UI Pack RPG Expansion, par Kenney (www.kenney.nl), licence CC0.",
	"Icônes des actions : 1-Bit Pack, par Kenney (www.kenney.nl), licence CC0.",
	"Police : Pixelify Sans, © 2021 The Pixelify Sans Project Authors, SIL Open Font License 1.1 (texte ci-dessous).",
]
const CREDITS_FONT_LICENSE := "Pixelify Sans — SIL Open Font License 1.1"
const CREDITS_TOOLS := "Outils"
const CREDITS_TOOLS_BODY := "Tests automatisés avec gdUnit4 (licence MIT), non inclus dans le jeu exporté."
const CREDITS_THIRD_PARTY := "Composants tiers de Godot Engine"
const CREDITS_LICENSES := "Textes des licences"
## Mention d'attribution officielle, recopiée mot pour mot depuis le SRD
## 5.2.1. Ne pas la traduire ni la reformuler (exigence de la licence).
const SRD_ATTRIBUTION := "This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode."
const DIALOGUE_HINT := "Clic ou Entrée pour continuer"
const DIALOGUE_SKIP := "Passer (Tab)"
const DIALOGUE_HISTORY := "Historique (H)"
const DIALOGUE_HISTORY_CLOSE := "Fermer l'historique (H)"
const LARGE_TEXT := "Texte agrandi"
const COMBAT_SPEED := "Vitesse des combats"
const COMBAT_SPEED_NAMES: Dictionary[int, String] = {
	0: "Lente",
	1: "Normale",
	2: "Rapide",
	3: "Pas à pas",
}
const COMBAT_SPEED_TOOLTIP := "Le rythme des tours adverses et des animations. Pas à pas : chaque action adverse attend un clic ou Espace."
## Vitesse « Pas à pas », pendant le tour adverse.
const STEP_HINT := "Pas à pas : clic ou Espace pour l'action suivante."
const COMBAT_CHOICES := "Choix en combat"
const CHOICE_ASK := "Demander"
const CHOICE_ALWAYS := "Toujours"
const CHOICE_NEVER := "Jamais"
const CHOICE_KEEP_BEST := "Garder le meilleur"
const INSPIRATION_ON_FAILURE := "Après un échec"
const INSPIRATION_ON_EVERY_DIE := "Après chaque dé"
const CHOICE_LABELS: Dictionary[String, String] = {
	"halfling_luck": "Chance du Halfelin",
	"savage_attacker": "Savage Attacker",
	"opportunity_attack": "Attaque d'opportunité",
	"heroic_inspiration": "Inspiration héroïque",
}
const CHOICE_TOOLTIPS: Dictionary[String, String] = {
	"halfling_luck":
	"Sur un 1 au d20 du Roublard : relancer (le nouveau jet s'impose). Toujours : relance sans demander.",
	"savage_attacker": "Une fois par tour, le Guerrier lance deux fois les dégâts de l'arme et garde l'un des jets.",
	"opportunity_attack":
	"Quand un ennemi quitte l'allonge d'un personnage. Toujours : attaque avec la première arme de corps à corps.",
	"heroic_inspiration": "Quand proposer de relancer un dé grâce à l'Inspiration héroïque du Guerrier.",
}
## Textes flottants au-dessus des pions.
const FLOAT_MISS := "Raté !"
const FLOAT_CRITICAL := "Critique !"

const DAMAGE_TYPES: Dictionary[DamageType.Type, String] = {
	DamageType.Type.ACID: "d'acide",
	DamageType.Type.BLUDGEONING: "contondants",
	DamageType.Type.COLD: "de froid",
	DamageType.Type.FIRE: "de feu",
	DamageType.Type.FORCE: "de force",
	DamageType.Type.LIGHTNING: "de foudre",
	DamageType.Type.NECROTIC: "nécrotiques",
	DamageType.Type.PIERCING: "perforants",
	DamageType.Type.POISON: "de poison",
	DamageType.Type.PSYCHIC: "psychiques",
	DamageType.Type.RADIANT: "radiants",
	DamageType.Type.SLASHING: "tranchants",
	DamageType.Type.THUNDER: "de tonnerre",
}

const REASONS: Dictionary[StringName, String] = {
	Action.COMBAT_OVER: "Le combat est terminé.",
	Action.NOT_YOUR_TURN: "Ce n'est pas votre tour.",
	Action.SAME_CELL: "Vous êtes déjà sur cette case.",
	Action.CELL_UNREACHABLE: "Case inaccessible.",
	Action.NOT_ENOUGH_MOVEMENT: "Pas assez de déplacement pour aller jusque-là.",
	Action.ACTION_ALREADY_USED: "Action déjà utilisée ce tour-ci.",
	Action.TARGET_NOT_ENEMY: "Ce n'est pas un ennemi.",
	Action.TARGET_DEAD: "La cible est morte.",
	Action.TARGET_OUT_OF_REACH: "Hors de portée : placez-vous sur une case adjacente.",
	Action.NO_WEAPON: "Arme indisponible : ni portée, ni au sol à portée de main.",
	Action.TARGET_OUT_OF_RANGE: "Hors de portée de l'arme.",
	Action.TARGET_NOT_VISIBLE: "Cible hors de vue : un obstacle la protège entièrement.",
	Action.NO_AMMUNITION: "Plus aucun exemplaire de cette arme.",
	Action.BONUS_ACTION_ALREADY_USED: "Action bonus déjà utilisée ce tour-ci.",
	Action.NO_USES_LEFT: "Plus aucune utilisation.",
	Action.FEATURE_UNAVAILABLE: "Capacité indisponible.",
	Action.DECISION_PENDING: "Une décision est en attente.",
	Action.NO_DECISION_PENDING: "Aucune décision en attente.",
	Action.NOT_YOUR_DECISION: "Ce n'est pas à vous de décider.",
	Action.INCAPACITATED: "Inconscient : impossible d'agir.",
	Action.ALREADY_HIDDEN: "Déjà caché.",
	Action.SEEN_BY_ENEMY: "Un ennemi vous voit : impossible de se cacher.",
	Action.NOTHING_TO_SEARCH: "Aucun ennemi caché à chercher.",
	Action.NO_TARGET: "Aucune cible à attaquer ici.",
	Action.NOT_PRONE: "Vous n'êtes pas à terre.",
	Action.NO_OFF_HAND_ATTACK: "Attaque de la main libre : attaquez d'abord avec une arme Légère (action Attaque).",
	Action.OFF_HAND_WEAPON: "Main libre : il faut une autre arme Légère que celle qui a déjà frappé.",
	Action.NOT_DYING: "Aider un allié : seulement s'il est mourant (à 0 PV, pas encore stabilisé).",
	Action.NO_FREE_HAND: "Pas de main libre.",
	Action.TOO_MANY_HAND_STEPS:
	"Trop de gestes pour ce tour : une arme sortie ou rangée pendant l'attaque, plus une interaction gratuite (Interagir).",
	Action.NOT_HELD: "Cette arme n'est pas en main.",
	Action.NOTHING_TO_PICK_UP: "Rien à ramasser ici.",
	Action.ITEM_OUT_OF_REACH: "Trop loin : on ramasse dans sa case ou une case voisine.",
	Action.NOTHING_TO_HANDLE: "Rien à sortir, ranger ni ramasser.",
	Action.TARGET_TOO_LARGE:
	"Trop grande : on n'agrippe ni ne pousse une créature de plus d'une taille au-dessus de soi.",
	Action.ALREADY_GRAPPLING: "Vous l'agrippez déjà.",
	Action.NOT_GRAPPLED: "Personne ne vous agrippe.",
	Action.NOT_GRAPPLING: "Vous n'agrippez personne.",
	Action.GRAPPLING_HAND: "Une main tient la créature agrippée : lâchez prise d'abord.",
	Action.NOT_READIED: "Ce n'est pas l'action préparée.",
	Action.INVALID_CHOICE: "Choix impossible.",
	Action.ALREADY_KNOWN: "Ce type de monstre est déjà connu.",
	Action.UNWILLING: "Il ne cèdera pas : ni en sang, ni le dernier debout.",
	Action.ALREADY_TRIED: "Cette façon a déjà échoué sur lui pendant ce combat.",
	Action.NOT_PROFICIENT: "On n'aide qu'avec une compétence que l'on maîtrise.",
}

## Identifiant de Second Wind dans la barre d'actions.
const SECOND_WIND_ID := &"second_wind"
## Identifiant du bouton Ramasser : l'action Interagir, réduite aux armes à
## portée de main.
const PICK_UP_ID := &"pick_up"
## Option « Assommer » du volet Attaque (icône ; pas une action du moteur :
## elle joue SetLethalAction).
const KNOCK_OUT_ID := &"knock_out"

## Noms des actions de la barre, tels que le SRD français les nomme.
const ACTION_NAMES: Dictionary[StringName, String] = {
	StandardAction.DASH: "Foncer",
	StandardAction.DISENGAGE: "Se désengager",
	StandardAction.DODGE: "Esquiver",
	SECOND_WIND_ID: SECOND_WIND,
	SearchAction.ID: "Chercher",
	StandUpAction.ID: "Se relever",
	HideAction.ID: "Se cacher",
	HelpAction.ID: "Aider",
	StudyAction.ID: "Étudier",
	InfluenceAction.ID: "Influencer",
	MagicAction.ID: "Magie",
	InteractAction.ID: "Interagir",
	PICK_UP_ID: "Ramasser",
	EscapeGrappleAction.ID: "Se libérer",
	ReleaseGrappleAction.ID: "Lâcher prise",
	ReadyAction.ID: "Préparer",
}

## Une phrase par action, pour sa bulle : elle doit rester courte.
const ACTION_DESCRIPTIONS: Dictionary[StringName, String] = {
	StandardAction.DASH: "Déplacement en plus, égal à votre vitesse, pour ce tour.",
	StandardAction.DISENGAGE: "Vos déplacements ne provoquent pas d'attaque d'opportunité ce tour-ci.",
	StandardAction.DODGE: "Jusqu'à votre prochain tour, les attaques des ennemis que vous voyez ont le désavantage.",
	SECOND_WIND_ID: "Regagnez 1d10 + 1 PV. Deux utilisations par partie.",
	SearchAction.ID: "Perception contre la Discrétion de chaque ennemi caché : atteinte, il est trouvé.",
	StandUpAction.ID: "Coûte la moitié de votre vitesse (3 cases).",
	HideAction.ID: "Discrétion contre DD 15, hors de vue de tout ennemi.",
	HelpAction.ID:
	"Au contact : distraire un ennemi (avantage à un allié) ou stabiliser un mourant (Médecine DD 10). Ou aider un allié en vue : avantage à son prochain test d'une compétence que vous maîtrisez.",
	StudyAction.ID:
	"Intelligence (Arcanes) DD 10 sur un ennemi en vue : réussi, ses PV, ses attaques et ses capacités sont connus pour toute la partie.",
	MagicAction.ID:
	"Baguette : Projectile magique, 1 à 3 charges, 3 à 5 fléchettes de 1d4 + 1 qui touchent toujours, à répartir entre les créatures en vue (24 cases).",
	InfluenceAction.ID:
	"Pousser un ennemi en sang, ou le dernier debout, à fuir (Intimidation) ou à se rendre (Persuasion) : DD 15, avec le désavantage.",
	InteractAction.ID: "Sortir, ranger ou ramasser une arme. Gratuit une fois par tour, puis une action.",
	PICK_UP_ID: "Ramasser une arme à portée de main. Gratuit une fois par tour, puis une action.",
	EscapeGrappleAction.ID: "Athlétisme ou Acrobaties contre le DD de la prise : réussi, vous êtes libre.",
	ReleaseGrappleAction.ID: "Relâcher la créature agrippée : votre main se libère.",
	ReadyAction.ID: "Choisir une réponse et son déclencheur : vous la jouerez par votre réaction.",
}

## Action Préparer : les réponses (sauf l'attaque, nommée d'après l'arme)
## et les déclencheurs, tels que le joueur les choisit.
const READY_RESPONSE_NAMES: Dictionary[StringName, String] = {
	ReadyAction.MOVE: "Se déplacer",
	StandardAction.DASH: "Foncer",
	StandardAction.DISENGAGE: "Se désengager",
	StandardAction.DODGE: "Esquiver",
	SearchAction.ID: "Chercher",
	HideAction.ID: "Se cacher",
	HelpAction.ID: "Aider",
	StudyAction.ID: "Étudier",
	InfluenceAction.ID: "Influencer",
	MagicAction.ID: "Magie",
	InteractAction.ID: "Interagir",
	EscapeGrappleAction.ID: "Se libérer",
}
## Préparer : les trois déplacements tiennent en une réponse, précisée
## ensuite (pour que la question garde au plus dix réponses).
const READY_MOVE_GROUP := "Se déplacer…"
const READY_MOVE_PROMPT := "Préparer un déplacement : lequel ?"
const READY_MAGIC_PROMPT := "Préparer Projectile magique : combien de charges ? Elles se dépensent tout de suite ; la Concentration garde le sort jusqu'à votre prochain tour."
const READY_RESPONSE_PROMPT := "Préparer : quelle réponse ?"

const READY_TRIGGER_NAMES: Dictionary[StringName, String] = {
	ReadyAction.ADJACENT: "Un ennemi arrive à mon contact",
	ReadyAction.IN_RANGE: "Un ennemi entre à portée",
	ReadyAction.APPEARS: "Un ennemi apparaît",
}
const READY_CELL_HINT := "Action préparée : cliquez la case où aller (case bleue) ; clic droit pour rester."
const READY_CELL_REFUSED := "Case hors de portée : choisissez une case bleue."

## Mains nues : la barre sous les armes (Frapper, Agripper, Pousser).
const UNARMED_DAMAGE := "Frapper"
const UNARMED_MODE_NAMES: Dictionary[StringName, String] = {
	WeaponDef.UNARMED_STRIKE: "Mains nues",
	UnarmedStrikeAction.GRAPPLE_ID: "Agripper",
	UnarmedStrikeAction.SHOVE_ID: "Pousser",
}
const UNARMED_MODE_DESCRIPTIONS: Dictionary[StringName, String] = {
	WeaponDef.UNARMED_STRIKE:
	"Coup de poing, de pied ou de tête : jet d'attaque (Force + maîtrise), 1 + Force dégâts contondants. Aucune main nécessaire.",
	UnarmedStrikeAction.GRAPPLE_ID:
	"La cible fait un jet de sauvegarde de Force ou de Dextérité (elle choisit). Raté : agrippée (vitesse 0, désavantage contre les autres que vous ; vous la traînez, chaque case coûte double). Il faut une main libre, qui reste prise.",
	UnarmedStrikeAction.SHOVE_ID:
	"La cible fait un jet de sauvegarde de Force ou de Dextérité (elle choisit). Raté : vous la repoussez d'une case ou la mettez à terre, au choix.",
}
const UNARMED_SECTION := "Mains nues"

## Coût de l'interaction avec un objet : gratuite la première fois du tour,
## l'action Utiliser ensuite.
const COST_UTILIZE := "Action (Utiliser)"
const HANDS_LABEL := "Mains"
const HAND_FREE := "libre"
const HANDS_FREE := "libres"
const GROUND_LABEL := "Au sol"
const INTERACT_PROMPT := "Interagir : que faire ?"

## Journal : « Guerrier fonce. »
const ACTION_LOG: Dictionary[StringName, String] = {
	StandardAction.DASH: "%s fonce : son déplacement double pour ce tour.",
	StandardAction.DISENGAGE: "%s se désengage : pas d'attaque d'opportunité contre lui ce tour-ci.",
	StandardAction.DODGE: "%s esquive : les attaques contre lui auront le désavantage.",
	HelpAction.ID: "%s prend l'action Aider.",
}

const EFFECT_NAMES: Dictionary[StringName, String] = {
	Effect.DODGING: "Esquive",
	Effect.DISENGAGED: "Désengagé",
	Effect.SAPPED: "Sapé",
	Effect.SLOWED: "Ralenti",
	Effect.HIDDEN: "Caché",
	Effect.PRONE: "À terre",
	Effect.VEXED: "Exposé (Vex)",
	Effect.HELPED: "Distrait",
	Effect.GRAPPLED: "Agrippé",
	Effect.READIED: "Préparé",
	Effect.ASSISTED: "Aidé",
	Effect.CONCENTRATING: "Concentration",
}

const EFFECT_APPLIED_LOG: Dictionary[StringName, String] = {
	Effect.DODGING: "%s esquive.",
	Effect.DISENGAGED: "%s se désengage.",
	Effect.SAPPED: "%s est sapé (Sap) : désavantage à sa prochaine attaque.",
	Effect.SLOWED: "%s est ralenti (Slow) : 10 ft (2 cases) de vitesse en moins.",
	Effect.HIDDEN: "%s se cache.",
	Effect.PRONE: "%s tombe à terre.",
	Effect.VEXED: "%s est exposé (Vex) : avantage à la prochaine attaque de celui qui l'a touché.",
	Effect.HELPED: "%s est distrait : la prochaine attaque d'un allié contre lui aura l'avantage.",
	Effect.GRAPPLED: "%s est agrippé : vitesse 0.",
	Effect.READIED: "%s prépare son action.",
	Effect.ASSISTED: "%s est aidé.",
	Effect.CONCENTRATING: "%s se concentre sur son sort préparé.",
}

const EFFECT_ENDED_LOG: Dictionary[StringName, String] = {
	Effect.DODGING: "%s n'esquive plus.",
	Effect.DISENGAGED: "%s n'est plus désengagé.",
	Effect.SAPPED: "%s n'est plus sapé.",
	Effect.SLOWED: "%s n'est plus ralenti.",
	Effect.HIDDEN: "%s n'est plus caché.",
	Effect.PRONE: "%s se relève.",
	Effect.VEXED: "%s n'est plus exposé (Vex).",
	Effect.HELPED: "%s n'est plus distrait.",
	Effect.GRAPPLED: "%s n'est plus agrippé.",
	Effect.READIED: "%s n'a plus d'action préparée.",
	Effect.ASSISTED: "%s n'est plus aidé.",
	Effect.CONCENTRATING: "%s relâche sa Concentration : le sort préparé se dissipe.",
}

## Maîtrises d'arme, nommées comme dans le SRD 5.2.1 (en anglais).
const MASTERY_DESCRIPTIONS: Dictionary[StringName, String] = {
	WeaponDef.GRAZE: "Graze : en cas d'échec, inflige quand même votre modificateur de caractéristique.",
	WeaponDef.SAP: "Sap : la cible touchée a le désavantage à sa prochaine attaque.",
	WeaponDef.SLOW: "Slow : la cible touchée perd 10 ft de vitesse jusqu'à votre prochain tour.",
	WeaponDef.NICK: "Nick : l'attaque supplémentaire de l'arme Légère fait partie de l'action Attaque.",
	WeaponDef.VEX: "Vex : avantage à votre prochaine attaque contre la cible touchée.",
}

const PROPERTY_NAMES: Dictionary[StringName, String] = {
	WeaponDef.FINESSE: "Finesse",
	WeaponDef.HEAVY: "Lourde",
	WeaponDef.LIGHT: "Légère",
	WeaponDef.THROWN: "Lancer",
	WeaponDef.TWO_HANDED: "Deux mains",
	WeaponDef.VERSATILE: "Polyvalente",
	WeaponDef.AMMUNITION: "Munitions",
}

## Pastille d'un effet sur un pion : une lettre.
const EFFECT_BADGES: Dictionary[StringName, String] = {
	Effect.DODGING: "E",
	Effect.DISENGAGED: "D",
	Effect.SAPPED: "S",
	Effect.SLOWED: "R",
	Effect.HIDDEN: "C",
	Effect.PRONE: "T",
	Effect.VEXED: "V",
	Effect.HELPED: "A",
	Effect.GRAPPLED: "G",
	Effect.READIED: "P",
	Effect.ASSISTED: "+",
	Effect.CONCENTRATING: "*",
}

## Raisons d'avantage ou de désavantage, affichées après le jet.
const ADVANTAGE_REASONS: Dictionary[StringName, String] = {
	AdvantageResolver.TARGET_DODGING: "la cible esquive",
	AdvantageResolver.ATTACKER_SAPPED: "attaquant sapé",
	AdvantageResolver.LONG_RANGE: "longue portée",
	AdvantageResolver.HOSTILE_NEARBY: "ennemi au contact",
	AdvantageResolver.ATTACKER_HIDDEN: "attaquant caché",
	AdvantageResolver.TARGET_UNSEEN: "cible invisible",
	AdvantageResolver.TARGET_UNCONSCIOUS: "cible inconsciente",
	AdvantageResolver.TARGET_PRONE: "cible à terre au contact",
	AdvantageResolver.TARGET_PRONE_FAR: "cible à terre, de loin",
	AdvantageResolver.ATTACKER_PRONE: "attaquant à terre",
	AdvantageResolver.TARGET_VEXED: "Vex",
	AdvantageResolver.TARGET_DISTRACTED: "cible distraite (Aider)",
	AdvantageResolver.ATTACKER_GRAPPLED: "attaquant agrippé",
	AdvantageResolver.HEAVY_WEAPON: "arme trop lourde",
}

## Causes de mort, pour le journal.
const DEATH_CAUSES: Dictionary[StringName, String] = {
	CombatantDiedEvent.MONSTER_AT_ZERO: "%s tombe à 0 PV et meurt.",
	CombatantDiedEvent.MASSIVE_DAMAGE: "Dégâts massifs : %s meurt sur le coup.",
	CombatantDiedEvent.DEATH_SAVES: "Troisième échec : %s meurt.",
}

const SHOVE_PUSH := "Repousser"
const SHOVE_PRONE := "À terre"

## Nom de ce qui est testé, dans les questions : « Attaque », « Discrétion »…
const TEST_NAMES: Dictionary[StringName, String] = {
	D20Test.ATTACK: "Attaque",
	D20Test.STEALTH: "Discrétion",
	D20Test.PERCEPTION: "Perception",
	D20Test.MEDICINE: "Médecine",
	D20Test.ARCANA: "Arcanes",
	D20Test.INTIMIDATION: "Intimidation",
	D20Test.PERSUASION: "Persuasion",
	D20Test.CONSTITUTION_SAVE: "Sauvegarde de Constitution",
	D20Test.DEATH_SAVE: "Jet contre la mort",
	D20Test.INITIATIVE: "Initiative",
	D20Test.STRENGTH_SAVE: "Sauvegarde de Force",
	D20Test.DEXTERITY_SAVE: "Sauvegarde de Dextérité",
	D20Test.ATHLETICS: "Athlétisme",
	D20Test.ACROBATICS: "Acrobaties",
}

## Caractéristiques des jets de sauvegarde, et compétences pour se libérer.
const SAVE_NAMES: Dictionary[Abilities.Ability, String] = {
	Abilities.Ability.STRENGTH: "Force",
	Abilities.Ability.DEXTERITY: "Dextérité",
}
const SKILL_NAMES: Dictionary[StringName, String] = {
	CharacterDef.ATHLETICS: "Athlétisme",
	CharacterDef.ACROBATICS: "Acrobaties",
	CharacterDef.STEALTH: "Discrétion",
	CharacterDef.PERCEPTION: "Perception",
	CharacterDef.MEDICINE: "Médecine",
	CharacterDef.INSIGHT: "Intuition",
	CharacterDef.INTIMIDATION: "Intimidation",
	CharacterDef.PERSUASION: "Persuasion",
	CharacterDef.DECEPTION: "Tromperie",
	CharacterDef.SLEIGHT_OF_HAND: "Escamotage",
	CharacterDef.ARCANA: "Arcanes",
	CharacterDef.HISTORY: "Histoire",
	CharacterDef.NATURE: "Nature",
	CharacterDef.RELIGION: "Religion",
}

## Arme qu'il ne maîtrise pas (ramassée) : pas de bonus de maîtrise.
const WEAPON_NOT_PROFICIENT := "Non maîtrisée : sans bonus de maîtrise au toucher."
## Arme Lourde sans 13 de Force (corps à corps) ou de Dextérité (distance).
const WEAPON_TOO_HEAVY := "Trop lourde (%s sous 13) : désavantage aux attaques."

## État de santé d'un ennemi quand ses PV exacts sont masqués.
const HEALTH_STATUS_NAMES: Dictionary[HealthStatus.Status, String] = {
	HealthStatus.Status.UNHURT: "Indemne",
	HealthStatus.Status.WOUNDED: "Blessé",
	HealthStatus.Status.BLOODIED: "En sang",
	HealthStatus.Status.DOWN: "Hors de combat",
}

const TERRAIN_NAMES: Dictionary[CellInfo.Terrain, String] = {
	CellInfo.Terrain.OBSTACLE: "Arbre",
	CellInfo.Terrain.LOW_WALL: "Palissade (muret)",
	CellInfo.Terrain.DIFFICULT: "Broussailles (terrain difficile)",
}

const TERRAIN_RULES: Dictionary[CellInfo.Terrain, String] = {
	CellInfo.Terrain.OBSTACLE: "Infranchissable. Bloque la vue : on ne peut ni voir ni viser à travers (abri total).",
	CellInfo.Terrain.LOW_WALL:
	"Infranchissable, mais on voit par-dessus. Qui est derrière a un abri partiel : +2 CA contre les attaques qui la traversent.",
	CellInfo.Terrain.DIFFICULT: "Chaque case coûte 2 cases de déplacement.",
}

const TOOLTIP_YOUR_TURN := "C'est son tour : ses ressources sont dans le panneau."
const TOOLTIP_HIDDEN := "Caché : dernière position connue."
const TOOLTIP_ALWAYS_CRITICAL := "Toute touche est critique."
const TOOLTIP_CANCELLED := "Avantage et désavantage s'annulent."

const BUDGET_ACTION := "Action"
const BUDGET_BONUS := "Bonus"
const BUDGET_REACTION := "Réaction"
const SECTION_WEAPONS := "Armes"
const SECTION_ATTACK_OPTION := "Option"
## Bouton « Plus… » de la barre : le volet des actions rares.
const MORE_ACTIONS := "Plus…"
## Bulle du bouton Attaque.
const ATTACK_TITLE := "Attaque"
const ATTACK_SLOT_HINT := "Clic sur un ennemi : attaquer. Clic ici : changer d'arme (gratuit)."
const COST_ACTION := "Action"
const COST_BONUS := "Action bonus"
const COST_MOVEMENT := "Déplacement"
const COST_FREE := "Gratuit"
const OFF_HAND_REMINDER_TOOLTIP := "Après une attaque avec une arme légère, cliquez à nouveau sur l'ennemi : attaque de la main libre, par une action bonus."
const PREVIEW_HIDE_CELLS := "Cases violettes : hors de vue de tous les ennemis."
const PREVIEW_HIDE_HERE := "Ici, personne ne vous voit : vous pouvez vous cacher."
const PREVIEW_HELP := "Cibles possibles entourées."
const PREVIEW_NO_THREAT := "Aucun ennemi ne vous menace en ce moment."
const PREVIEW_NO_HIDDEN := "Aucun ennemi caché."

## Ce que coûte chaque action de la barre.
const ACTION_COSTS: Dictionary[StringName, String] = {
	StandardAction.DASH: COST_ACTION,
	StandardAction.DISENGAGE: COST_ACTION,
	StandardAction.DODGE: COST_ACTION,
	SECOND_WIND_ID: COST_BONUS,
	SearchAction.ID: COST_ACTION,
	StandUpAction.ID: COST_MOVEMENT,
	HideAction.ID: COST_ACTION,
	HelpAction.ID: COST_ACTION,
	StudyAction.ID: COST_ACTION,
	InfluenceAction.ID: COST_ACTION,
	MagicAction.ID: COST_ACTION,
	InteractAction.ID: COST_FREE,
	PICK_UP_ID: COST_FREE,
	EscapeGrappleAction.ID: COST_ACTION,
	ReleaseGrappleAction.ID: COST_FREE,
	ReadyAction.ID: COST_ACTION,
}

const SHEET_CLOSE := "Échap, clic ou clic droit pour fermer"
const SHEET_EFFECTS := "Effets"
const SHEET_ATTACKS := "Attaques"
const SHEET_TRAITS := "Traits"
const SHEET_RESOURCES := "Ressources"
const SHEET_SKILLS := "Compétences"
const SHEET_ENEMY := "ennemi"
const SHEET_ALLY := "allié"
const SHEET_DOWN := "Inconscient : vitesse 0, ne peut pas agir ; au contact, toute touche contre lui est critique."
const SHEET_KNOCKED_OUT := "Assommé : à 1 PV et inconscient, sans jet contre la mort ; il se réveille s'il regagne des PV, ou après un repos court."
const KNOCK_OUT := "Assommer"
const KNOCK_OUT_TOOLTIP := "Au corps à corps, une attaque qui ferait tomber la cible à 0 PV la laisse à 1 PV, assommée. Reste actif jusqu'à ce que vous le retiriez."
const AFTERMATH_HINT := "Plus d'ennemi debout : stabilisez le mourant (Aider au contact, Médecine DD 10)."
const TACTICAL_LEGEND := "Vue tactique : sombre = arbre (bloque passage et vue), « +2 » = palissade (abri partiel), « x2 » = broussailles (2 cases), rouge = zone de menace."
const TACTICAL_HINT := "Clic droit sur un pion : sa fiche. Alt maintenu : vue tactique."

## Ce que fait chaque effet, en clair (SRD 5.2.1).
const EFFECT_DESCRIPTIONS: Dictionary[StringName, String] = {
	Effect.DODGING:
	"jusqu'au début de son prochain tour, les attaques contre lui ont le désavantage s'il voit l'attaquant.",
	Effect.DISENGAGED: "ses déplacements ne provoquent pas d'attaque d'opportunité jusqu'à la fin de son tour.",
	Effect.SAPPED:
	"désavantage à sa prochaine attaque (maîtrise Sap), jusqu'au début du prochain tour de qui l'a touché.",
	Effect.SLOWED:
	"vitesse réduite de 10 ft, soit 2 cases (maîtrise Slow), jusqu'au début du prochain tour de qui l'a touché.",
	Effect.HIDDEN:
	"ses ennemis ne savent pas où il est tant qu'ils ne l'ont pas trouvé ; avantage à ses attaques, désavantage aux attaques contre lui.",
	Effect.PRONE:
	"au contact, on l'attaque avec l'avantage ; à distance, avec le désavantage. Désavantage à ses attaques. Il rampe (chaque case coûte double) ou se relève pour la moitié de sa vitesse.",
	Effect.VEXED: "la prochaine attaque de qui l'a touché contre lui a l'avantage (maîtrise Vex).",
	Effect.HELPED: "la prochaine attaque d'un allié de l'aidant contre lui a l'avantage (action Aider).",
	Effect.GRAPPLED:
	"vitesse 0 ; désavantage à ses attaques contre un autre que son agrippeur, qui peut le traîner. Il se libère par une action (Athlétisme ou Acrobaties contre le DD de la prise).",
	Effect.READIED:
	"une action prête, jouée par sa réaction quand son déclencheur se produit, jusqu'au début de son prochain tour.",
	Effect.CONCENTRATING:
	"garde un sort préparé jusqu'au début de son prochain tour ; des dégâts demandent une sauvegarde de Constitution (DD 10 ou la moitié des dégâts), et tomber inconscient la brise.",
	Effect.ASSISTED:
	"avantage à son prochain test de la compétence choisie par l'aidant, avant le début du prochain tour de l'aidant (action Aider).",
}

## Traits de fiche qui ne sont pas des constantes de CharacterDef : on les
## déduit des champs de la fiche (voir `traits_of`).
const SECOND_WIND_TRAIT := &"second_wind"
const HEROIC_INSPIRATION_TRAIT := &"heroic_inspiration"
const SNEAK_ATTACK_TRAIT := &"sneak_attack"
const ADVANTAGE_DAMAGE_TRAIT := &"advantage_damage"

const TRAIT_NAMES: Dictionary[StringName, String] = {
	CharacterDef.GREAT_WEAPON_FIGHTING: "Great Weapon Fighting",
	CharacterDef.SAVAGE_ATTACKER: "Savage Attacker",
	CharacterDef.NIMBLE_ESCAPE: "Fuite agile (Nimble Escape)",
	CharacterDef.ALERT: "Alert",
	CharacterDef.HALFLING_LUCK: "Chance du Halfelin",
	CharacterDef.NATURALLY_STEALTHY: "Discrétion naturelle",
	CharacterDef.SKILLED: "Skilled",
	SECOND_WIND_TRAIT: SECOND_WIND,
	HEROIC_INSPIRATION_TRAIT: HEROIC_INSPIRATION,
	SNEAK_ATTACK_TRAIT: SNEAK_ATTACK,
	ADVANTAGE_DAMAGE_TRAIT: "Dégâts avec l'avantage",
}

const TRAIT_DESCRIPTIONS: Dictionary[StringName, String] = {
	CharacterDef.GREAT_WEAPON_FIGHTING:
	"avec une arme de corps à corps à deux mains, chaque 1 ou 2 d'un dé de dégâts compte comme un 3.",
	CharacterDef.SAVAGE_ATTACKER:
	"une fois par tour, lance deux fois les dés de dégâts de l'arme et garde le meilleur résultat.",
	CharacterDef.NIMBLE_ESCAPE: "se désengager ou se cacher par une action bonus.",
	CharacterDef.ALERT:
	"ajoute sa maîtrise à l'initiative, et peut échanger son initiative avec un allié au début du combat.",
	CharacterDef.HALFLING_LUCK: "un 1 au d20 d'un jet d'attaque, d'un test ou d'un jet de sauvegarde est relancé.",
	CharacterDef.NATURALLY_STEALTHY: "peut se cacher derrière une créature plus grande que lui.",
	CharacterDef.SKILLED: "trois compétences maîtrisées en plus (don d'origine de l'Humain).",
	SECOND_WIND_TRAIT: "action bonus : regagne 1d10 + son niveau en PV.",
	HEROIC_INSPIRATION_TRAIT: "relance un dé de son choix, une fois.",
	SNEAK_ATTACK_TRAIT:
	"une fois par tour, dégâts en plus avec une arme de finesse ou à distance, si l'attaque a l'avantage ou si un allié est au contact de la cible.",
	ADVANTAGE_DAMAGE_TRAIT: "dégâts en plus quand l'attaque a l'avantage.",
}

## Influencer : les deux façons, dans la barre.
const INFLUENCE_OPTIONS: Dictionary[StringName, String] = {
	CharacterDef.INTIMIDATION: "Intimider : fuir",
	CharacterDef.PERSUASION: "Persuader : se rendre",
}
const INFLUENCE_ARMED_HINT := "Influencer : cliquez un ennemi en sang, ou le dernier debout (clic ailleurs pour annuler)."
const PREVIEW_INFLUENCE := "Ennemis prêts à céder entourés."
## Texte flottant au-dessus d'un ennemi qui quitte le combat.
const FLOAT_FLED := "Fuit !"
const FLOAT_SURRENDERED := "Se rend !"

## Fiche d'un monstre pas encore étudié : ce qui reste caché.
const SHEET_UNKNOWN := "Inconnu : l'action Étudier (Intelligence (Arcanes) DD 10) révèle ses PV, ses attaques et ses capacités."
const STUDY_ARMED_HINT := "Étudier : cliquez un ennemi en vue (clic ailleurs pour annuler)."
const PREVIEW_STUDY := "Ennemis à étudier entourés."


## Page « Commandes » du menu Pause : un geste par ligne, la touche en or.
## Les touches des armes suivent la disposition du clavier.
static func controls_text() -> String:
	var lines: PackedStringArray = []
	var row := func(keys: String, what: String) -> void: lines.append("%s : %s" % [colored(keys, Palette.GOLD), what])
	row.call(
		"Clic",
		"se déplacer sur une case bleue, attaquer un ennemi avec l'arme choisie, stabiliser un allié mourant au contact"
	)
	row.call("Maj + clic", "attaquer une case à l'aveugle (ennemi caché)")
	row.call("Clic droit", "la fiche d'un pion ou d'une pastille d'initiative")
	row.call("Alt maintenu", "la vue tactique (terrain, zones de menace)")
	var actions: PackedStringArray = []
	for id: StringName in KeyMap.ACTION_KEYS:
		actions.append("%s %s" % [OS.get_keycode_string(KeyMap.ACTION_KEYS[id]), ACTION_NAMES[id]])
	row.call("1 à 0", ", ".join(actions))
	var weapons: PackedStringArray = []
	for key in KeyMap.WEAPON_KEYS:
		weapons.append(KeyMap.physical_label(key))
	row.call(" ".join(weapons), "choisir la première, deuxième ou troisième arme")
	var unarmed: PackedStringArray = []
	for key in KeyMap.UNARMED_KEYS:
		unarmed.append(KeyMap.physical_label(key))
	row.call(
		" ".join(unarmed),
		(
			"%s, %s, %s (mains nues)"
			% [
				UNARMED_DAMAGE,
				UNARMED_MODE_NAMES[UnarmedStrikeAction.GRAPPLE_ID],
				UNARMED_MODE_NAMES[UnarmedStrikeAction.SHOVE_ID]
			]
		)
	)
	row.call(KeyMap.physical_label(KeyMap.KNOCK_OUT_KEY), KNOCK_OUT)
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[PICK_UP_ID]),
		"%s une arme à portée, sinon %s" % [ACTION_NAMES[PICK_UP_ID], ACTION_NAMES[InteractAction.ID].to_lower()]
	)
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[ReleaseGrappleAction.ID]),
		ACTION_NAMES[ReleaseGrappleAction.ID]
	)
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[StudyAction.ID]),
		"%s un ennemi" % ACTION_NAMES[StudyAction.ID]
	)
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[InfluenceAction.ID]),
		"%s un ennemi (fuir ou se rendre)" % ACTION_NAMES[InfluenceAction.ID]
	)
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[MagicAction.ID]),
		"%s : la baguette (Projectile magique)" % ACTION_NAMES[MagicAction.ID]
	)
	row.call(END_TURN_KEY, END_TURN)
	row.call("Clic ou %s" % END_TURN_KEY, "action adverse suivante, en vitesse Pas à pas (Options)")
	row.call("O / N, 1, 2…", "répondre à une question")
	row.call(ESCAPE_KEY, "fermer un volet, revenir en arrière, ou ce menu")
	return "\n".join(lines)


## Deuxième étape de Préparer, avec la réponse choisie.
static func ready_trigger_prompt(response: String) -> String:
	return "%s : quand ?" % response


## Réponse préparée, en clair : « attaquer (Épée à deux mains) », « agripper »,
## « se déplacer ».
static func ready_response(plan: ReadiedPlan) -> String:
	if plan.response == ReadyAction.ATTACK:
		if plan.is_grapple_or_shove():
			return UNARMED_MODE_NAMES[plan.unarmed_mode].to_lower()
		return "attaquer (%s)" % plan.weapon.display_name
	if plan.response == MagicAction.ID:
		return (
			"Projectile magique (%s, %s)"
			% [_count(plan.charges, "charge"), _count(MagicAction.darts_for(plan.charges), "fléchette")]
		)
	return READY_RESPONSE_NAMES[plan.response].to_lower()


## Option « Attaquer » de la question Préparer : l'arme choisie se lit sur
## son icône (et dans le déclencheur « à portée ») ; Agripper ou Pousser
## sont nommés.
static func ready_attack_option(weapon: WeaponDef, unarmed_mode: StringName) -> String:
	if weapon.is_unarmed() and UNARMED_MODE_NAMES.has(unarmed_mode) and unarmed_mode != WeaponDef.UNARMED_STRIKE:
		return UNARMED_MODE_NAMES[unarmed_mode]
	return "Attaquer"


## Option « à portée » de la question Préparer : « Un ennemi entre à portée
## (Arc court) ».
static func ready_trigger_option(trigger: StringName, weapon: WeaponDef) -> String:
	if trigger == ReadyAction.IN_RANGE:
		return "%s (%s)" % [READY_TRIGGER_NAMES[trigger], weapon.display_name]
	return READY_TRIGGER_NAMES[trigger]


## Déclencheur en clair, pour le journal.
static func ready_trigger(plan: ReadiedPlan) -> String:
	match plan.trigger:
		ReadyAction.ADJACENT:
			return "si un ennemi arrive à son contact"
		ReadyAction.IN_RANGE:
			return "si un ennemi entre à portée (%s)" % plan.weapon.display_name
	return "si un ennemi apparaît"


## Journal : « Roublard prépare son action : attaquer (Arc court), si un
## ennemi apparaît. »
static func readied_line(event: ReadiedEvent) -> String:
	return (
		"%s prépare son action : %s, %s."
		% [event.plan.combatant.display_name, ready_response(event.plan), ready_trigger(event.plan)]
	)


static func ready_triggered_line(event: ReadyTriggeredEvent) -> String:
	return (
		"Déclencheur : %s. %s peut réagir (action préparée)."
		% [_trigger_happened(event.plan, event.trigger), event.readier.display_name]
	)


static func _trigger_happened(plan: ReadiedPlan, trigger: Combatant) -> String:
	match plan.trigger:
		ReadyAction.ADJACENT:
			return "%s arrive au contact de %s" % [trigger.display_name, plan.combatant.display_name]
		ReadyAction.IN_RANGE:
			return "%s entre à portée de %s" % [trigger.display_name, plan.combatant.display_name]
	return "%s apparaît : %s le voit" % [trigger.display_name, plan.combatant.display_name]


static func readied_taken_line(event: ReadiedTakenEvent) -> String:
	return "%s réagit : %s (action préparée)." % [event.combatant.display_name, ready_response(event.plan)]


## Question du déclencheur : « Gobelin guerrier 1 entre à portée.
## Action préparée : attaquer (Arc court) ? »
static func ready_prompt(window: ReadyWindow) -> String:
	return "%s.\nAction préparée : %s ?" % [_trigger_happened(window.plan, window.trigger), ready_response(window.plan)]


static func reason(code: StringName) -> String:
	return REASONS.get(code, str(code))


static func damage_type(type: DamageType.Type) -> String:
	return DAMAGE_TYPES[type]


static func action_name(kind: StringName) -> String:
	return ACTION_NAMES[kind]


static func effect_name(id: StringName) -> String:
	return EFFECT_NAMES.get(id, str(id))


## Liste des effets d'un combattant : « Effets : Esquive, Désengagé ».
static func effects_line(ids: Array[StringName]) -> String:
	var names: PackedStringArray = []
	for id in ids:
		names.append(effect_name(id))
	return "%s : %s" % [EFFECTS, ", ".join(names)]


## Question posée au joueur quand un ennemi quitte son allonge : avec
## quelle arme, ou quelle option de la frappe à mains nues.
static func reaction_weapon_prompt(mover: Combatant) -> String:
	return "%s quitte votre allonge.\nAttaque d'opportunité : avec quoi ?" % mover.display_name


## Une réponse à l'attaque d'opportunité : « Épée à deux mains »,
## « Mains nues : frapper », « Agripper », « Pousser ».
static func reaction_option(weapon: WeaponDef) -> String:
	return "%s : %s" % [weapon.display_name, UNARMED_DAMAGE.to_lower()] if weapon.is_unarmed() else weapon.display_name


## Pousser : la cible a raté sa sauvegarde.
static func shove_prompt(window: ShoveWindow) -> String:
	return "%s rate sa sauvegarde.\nLe repousser d'une case, ou le mettre à terre ?" % window.target.display_name


## Compétences d'une fiche, avec leur bonus : « Acrobaties + 3, Athlétisme
## + 5… » (par ordre alphabétique). Vide sans compétence notée.
static func skills_line(definition: CharacterDef) -> String:
	var parts: PackedStringArray = []
	for skill: StringName in definition.skill_bonuses:
		parts.append("%s %s" % [SKILL_NAMES.get(skill, str(skill)), signed(definition.skill_bonus(skill))])
	parts.sort()
	return ", ".join(parts)


## « Attaque : 7 contre CA 15, ratée » ; « Discrétion : 12 contre DD 15,
## réussie » ; « Initiative : 14 » ; « Jet contre la mort : 4, un échec ».
static func test_summary(test: D20Test) -> String:
	var name: String = TEST_NAMES.get(test.label, str(test.label))
	if test.label == D20Test.DEATH_SAVE:
		var natural := test.roll.natural
		if natural == 20:
			return "%s : 20, il se relève" % name
		if natural >= HitPoints.DEATH_SAVE_DC:
			return "%s : %d, une réussite" % [name, natural]
		return "%s : %d, %s" % [name, natural, "deux échecs" if natural == 1 else "un échec"]
	if test.target_number <= 0:
		return "%s : %d" % [name, test.total()]
	var against := ARMOR_CLASS if test.kind == D20Test.Kind.ATTACK else "DD"
	var outcome := "réussi" if test.is_success() else "raté"
	if test.kind == D20Test.Kind.ATTACK:
		outcome = "touché" if test.is_success() else "raté"
	return "%s : %d contre %s %d, %s" % [name, test.total(), against, test.target_number, outcome]


## Chance du Halfelin : un d20 montre un 1.
static func luck_prompt(test: D20Test) -> String:
	return (
		"%s.\n%s : relancer le 1 ? (le nouveau jet s'impose)"
		% [test_summary(test), TRAIT_NAMES[CharacterDef.HALFLING_LUCK]]
	)


## Inspiration héroïque sur un d20.
static func inspiration_prompt(test: D20Test) -> String:
	return "%s.\nRelancer le d20 grâce à l'%s ?" % [test_summary(test), HEROIC_INSPIRATION.to_lower()]


## Inspiration héroïque sur les dégâts : le plus bas des dés de l'arme.
static func damage_inspiration_prompt(result: AttackResult) -> String:
	var lowest := result.damage_roll.natural_rolls.min() as int
	return (
		"Dégâts (%s) : %s.\nRelancer le dé le plus bas (%d) grâce à l'%s ?"
		% [
			result.weapon.display_name,
			_damage_detail(result.damage_roll),
			lowest,
			HEROIC_INSPIRATION.to_lower(),
		]
	)


## Savage Attacker : quel jet de dégâts garder ?
static func savage_attacker_prompt(window: SavageAttackerWindow) -> String:
	return (
		"%s (%s) : deux jets de dégâts. Lequel garder ?"
		% [TRAIT_NAMES[CharacterDef.SAVAGE_ATTACKER], window.result.weapon.display_name]
	)


## Réponse possible : « 12 (2d6+3 : 5 + 4 + 3) ».
static func damage_choice(roll: DiceRoll) -> String:
	return "%d (%s)" % [roll.total, _damage_detail(roll)]


## Repos court : dépenser le dé de vie de ce personnage ?
static func hit_die_prompt(definition: CharacterDef, member: PartyMember) -> String:
	var constitution := Abilities.modifier(definition.constitution)
	return (
		"Repos court : %s (%s %d / %d) dépense-t-il son dé de vie ?\n(d%d %s, au moins 1 PV ; il ne revient qu'au repos long)"
		% [
			definition.display_name,
			HIT_POINTS,
			member.hp,
			definition.max_hp,
			definition.hit_die,
			signed(constitution).replace(" ", ""),
		]
	)


## Égalité d'initiative entre personnages.
static func initiative_tie_prompt(window: InitiativeTieWindow, state: CombatState) -> String:
	return "Égalité d'initiative (%d) : qui joue en premier ?" % _initiative_of(window.tied[0], state)


## « Jets contre la mort : 1 réussite, 2 échecs ».
static func death_saves_line(combatant: Combatant) -> String:
	return (
		"%s : %s, %s"
		% [
			DEATH_SAVES,
			_count(combatant.death_save_successes, "réussite"),
			_count(combatant.death_save_failures, "échec"),
		]
	)


static func _count(value: int, noun: String) -> String:
	return "%d %s%s" % [value, noun, "" if value <= 1 else "s"]


## « Second souffle : 2 / 2 · Inspiration héroïque : oui ». Pour le
## Roublard : « Attaque sournoise : disponible ». `sneak_attack_used` : déjà
## servie ce tour-ci.
static func resources_line(combatant: Combatant, sneak_attack_used: bool = false) -> String:
	var parts: PackedStringArray = []
	if not combatant.definition.sneak_attack_dice.is_empty():
		parts.append(
			(
				"%s (%s) : %s"
				% [
					SNEAK_ATTACK,
					combatant.definition.sneak_attack_dice,
					"utilisée ce tour-ci" if sneak_attack_used else "disponible"
				]
			)
		)
	if combatant.definition.second_wind_uses > 0:
		parts.append("%s : %d / %d" % [SECOND_WIND, combatant.second_wind_uses, combatant.definition.second_wind_uses])
	if combatant.definition.heroic_inspiration:
		parts.append("%s : %s" % ["Inspiration", "oui" if combatant.heroic_inspiration else "non"])
	for weapon in combatant.weapons:
		if weapon.kind == WeaponDef.Kind.ITEM and Inventory.carried(combatant, weapon) > 0:
			parts.append("%s : %s" % [weapon.short_name, _count(combatant.quantity_of(weapon.id), "charge")])
	return " · ".join(parts)


## Ce qu'il tient : « Mains : Épée à deux mains · libre », « Mains : Épée
## à deux mains · agrippe Gobelin guerrier ».
static func hands_line(combatant: Combatant, state: CombatState) -> String:
	var names: PackedStringArray = []
	for weapon in combatant.held:
		names.append(weapon.display_name)
	for target in Grappling.grappled_by(state, combatant):
		names.append("agrippe %s" % target.display_name)
	var free := Grappling.free_hands(state, combatant)
	if free == 1:
		names.append(HAND_FREE)
	elif free >= 2:
		names.append(HANDS_FREE)
	return "%s : %s" % [HANDS_LABEL, " · ".join(names)]


## Où est cette arme : « En main. », « 7 rangés. », « Au sol, à portée de
## main. »
static func weapon_whereabouts(combatant: Combatant, weapon: WeaponDef, state: CombatState) -> String:
	var parts: PackedStringArray = []
	var held := combatant.held.count(weapon)
	var stowed := Inventory.stowed(combatant, weapon)
	if held > 0:
		parts.append("en main" if held == 1 else "%d en main" % held)
	if stowed > 0:
		if Inventory.stacks(combatant, weapon):
			parts.append("%d rangé%s" % [stowed, "s" if stowed > 1 else ""])
		else:
			parts.append("rangée")
	if GroundItems.item_in_reach(state, combatant, weapon.id) != null:
		parts.append("au sol à portée de main")
	elif held == 0 and stowed == 0:
		parts.append("au sol, hors de portée" if _lies_on_ground(state, weapon) else "plus aucune")
	var text := ", ".join(parts)
	return text.left(1).to_upper() + text.substr(1) + "."


static func _lies_on_ground(state: CombatState, weapon: WeaponDef) -> bool:
	for item in state.ground:
		if item.weapon.id == weapon.id:
			return true
	return false


## Armes posées sur une case : « Au sol : Javelot ×2, Dague ».
static func ground_line(items: Array[GroundItem]) -> String:
	var counts: Dictionary[String, int] = {}
	for item in items:
		counts[item.weapon.display_name] = counts.get(item.weapon.display_name, 0) + 1
	var names: PackedStringArray = []
	for name: String in counts:
		names.append(name if counts[name] == 1 else "%s ×%d" % [name, counts[name]])
	return "%s : %s" % [GROUND_LABEL, ", ".join(names)]


## Un geste proposé par le bouton Interagir : « Ramasser : Javelot ».
static func hand_step_option(step: HandStep) -> String:
	match step.kind:
		HandStep.Kind.DRAW:
			return "Sortir : %s" % step.weapon.display_name
		HandStep.Kind.STOW:
			return "Ranger : %s" % step.weapon.display_name
	return "Ramasser : %s" % step.weapon.display_name


## Gestes faits avant une attaque, pour sa bulle : « Range le fléau
## (pendant l'attaque) ».
static func hands_plan_line(plan: HandsPlan) -> String:
	var parts: PackedStringArray = []
	for i in plan.steps.size():
		var step := plan.steps[i]
		var during := plan.during_attack and i == 0
		parts.append(
			(
				"%s %s (%s)"
				% [
					_step_verb(step.kind),
					step.weapon.display_name.to_lower(),
					"pendant l'attaque" if during else "interaction gratuite"
				]
			)
		)
	return "Avant de frapper : " + ", ".join(parts) + "."


static func _step_verb(kind: HandStep.Kind) -> String:
	match kind:
		HandStep.Kind.DRAW:
			return "sort"
		HandStep.Kind.STOW:
			return "range"
	return "ramasse"


## Journal : « Guerrier sort son fléau. », « Guerrier ramasse un javelot
## (action Utiliser). »
static func hands_changed_line(event: HandsChangedEvent) -> String:
	var name := event.step.weapon.display_name.to_lower()
	var line := ""
	match event.step.kind:
		HandStep.Kind.DRAW:
			line = "%s sort : %s." % [event.combatant.display_name, name]
		HandStep.Kind.STOW:
			line = "%s range : %s." % [event.combatant.display_name, name]
		HandStep.Kind.PICK_UP:
			line = "%s ramasse : %s." % [event.combatant.display_name, name]
	if event.utilize:
		line = line.trim_suffix(".") + " (action Utiliser)."
	return line


## Journal : « Guerrier, inconscient, lâche : épée à deux mains. »
static func weapons_dropped_line(event: WeaponsDroppedEvent) -> String:
	var names: PackedStringArray = []
	for weapon in event.weapons:
		names.append(weapon.display_name.to_lower())
	return "%s, inconscient, lâche ce qu'il tient : %s." % [event.combatant.display_name, ", ".join(names)]


## Texte d'un bouton d'arme : « Javelot ×8 ».
static func weapon_button(combatant: Combatant, weapon: WeaponDef) -> String:
	var name := weapon.short_name if not weapon.short_name.is_empty() else weapon.display_name
	if combatant.quantities.has(weapon.id):
		return "%s ×%d" % [name, combatant.quantity(weapon)]
	return name


## Texte du bouton Attaque de la barre : l'arme choisie, et la flèche de
## son volet (« Arc ×20 ▲ »).
static func attack_button(weapon_name: String) -> String:
	return "%s ▲" % weapon_name


## Fiche d'une arme pour l'infobulle : bonus, dégâts, portée, propriétés,
## maîtrise, et ce qui la gêne (non maîtrisée, trop lourde).
@warning_ignore("integer_division")
static func weapon_tooltip(combatant: Combatant, weapon: WeaponDef) -> String:
	var expression := weapon.base_damage().with_modifier(combatant.damage_modifier(weapon))
	var lines: PackedStringArray = [
		(
			"%s : %s au toucher, %s dégâts %s"
			% [weapon.display_name, signed(combatant.attack_bonus(weapon)), expression, damage_type(weapon.damage_type)]
		),
	]
	if weapon.has_range():
		(
			lines
			. append(
				(
					"Portée %d / %d ft (%s / %s)"
					% [
						weapon.range_normal_feet,
						weapon.range_long_feet,
						squares(weapon.range_normal_feet / CombatState.FEET_PER_SQUARE),
						squares(weapon.range_long_feet / CombatState.FEET_PER_SQUARE),
					]
				)
			)
		)
	var properties: PackedStringArray = []
	for property in weapon.properties:
		properties.append(PROPERTY_NAMES.get(property, str(property)))
	if not properties.is_empty():
		lines.append("Propriétés : %s" % ", ".join(properties))
	if combatant.definition.masters(weapon):
		lines.append(MASTERY_DESCRIPTIONS.get(weapon.mastery, str(weapon.mastery)))
	if not combatant.definition.is_proficient(weapon):
		lines.append(WEAPON_NOT_PROFICIENT)
	if AdvantageResolver.is_too_heavy(combatant, weapon):
		lines.append(
			(
				WEAPON_TOO_HEAVY
				% (
					SAVE_NAMES[Abilities.Ability.DEXTERITY]
					if weapon.kind == WeaponDef.Kind.RANGED
					else SAVE_NAMES[Abilities.Ability.STRENGTH]
				)
			)
		)
	return "\n".join(lines)


static func squares(count: int) -> String:
	return "%d case%s" % [count, "" if count <= 1 else "s"]


## État d'un combattant sur sa pastille d'initiative, sous sa barre de PV :
## ce qui prime (mort, assommé, caché, stabilisé, mourant et ses jets contre
## la mort, dessinés en cases à la place de la barre), sinon ses PV exacts ou
## approximatifs.
static func chip_status(combatant: Combatant, exact: bool, hidden: bool) -> String:
	if combatant.is_dead:
		return "Mort"
	if combatant.knocked_out:
		return "Assommé"
	if hidden:
		return "Caché"
	if combatant.is_stable:
		return "Stabilisé"
	if combatant.is_dying():
		return "Mourant"
	if not exact:
		return HEALTH_STATUS_NAMES[HealthStatus.of_combatant(combatant)]
	return "%d / %d" % [combatant.hp, combatant.definition.max_hp]


## En-tête d'un nouveau round dans le journal.
static func round_header(round: int) -> String:
	return "Round %d" % round


## « abri partiel, +2 CA ».
static func cover_text(bonus: int) -> String:
	return "abri partiel, +%d %s" % [bonus, ARMOR_CLASS]


## « 55 % ».
static func percent(chance: float) -> String:
	return "%d %%" % roundi(chance * 100.0)


static func _range_text(low: int, high: int) -> String:
	return str(low) if low == high else "%d à %d" % [low, high]


## Prévision d'Agripper ou de Pousser, d'après le moteur : « 50 % qu'il
## rate sa sauvegarde (Dextérité + 2 contre DD 13) », puis l'effet.
## `push_possible` : il y a une case où le repousser.
static func unarmed_tooltip(
	mode: StringName,
	dc: int,
	ability: Abilities.Ability,
	bonus: int,
	fail_chance: float,
	auto_fail: bool,
	push_possible: bool
) -> String:
	var lines: PackedStringArray = []
	lines.append(colored("%s · %s" % [UNARMED_SECTION, UNARMED_MODE_NAMES[mode]], Palette.MUTED))
	var save := (
		"inconscient : échec d'office" if auto_fail else "%s %s contre DD %d" % [SAVE_NAMES[ability], signed(bonus), dc]
	)
	lines.append("%s qu'il rate sa sauvegarde (%s)" % [colored("[b]%s[/b]" % percent(fail_chance), Palette.GOLD), save])
	if mode == UnarmedStrikeAction.GRAPPLE_ID:
		lines.append("Raté : agrippé, vitesse 0 ; vous le traînez.")
	elif push_possible:
		lines.append("Raté : repoussé d'une case ou à terre, au choix.")
	else:
		lines.append("Raté : à terre (pas de place pour le repousser).")
	return "\n".join(lines)


## Bulle d'un bouton « Mains nues » : ce que fait l'option, avec les
## nombres du personnage.
static func unarmed_mode_tooltip(combatant: Combatant, mode: StringName, dc: int) -> String:
	var lines: PackedStringArray = [UNARMED_MODE_DESCRIPTIONS[mode]]
	if mode == WeaponDef.UNARMED_STRIKE:
		lines.append(weapon_tooltip(combatant, WeaponDef.unarmed_strike()))
	else:
		lines.append(
			"DD %d (8 + Force + maîtrise). Une attaque de l'action Attaque, ou une attaque d'opportunité." % dc
		)
	return "\n".join(lines)


## Bulle d'un trajet en traînant une créature agrippée.
static func drag_note(dragged: Array[Combatant]) -> String:
	return "Vous traînez %s : chaque case coûte 1 de plus." % _names(dragged)


## Aide au survol de la dernière position connue d'un ennemi caché.
static func blind_attack_hint(weapon: WeaponDef) -> String:
	return "Attaque à l'aveugle (%s) : désavantage, et ratée si personne n'est là." % weapon.display_name


# --- Bulle au survol du plateau ------------------------------------------------


## Couleur en BBCode : « [color=#ffd94d]texte[/color] ».
static func colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


## PV montrés : les chiffres (« PV 7 / 10 ») si `exact`, sinon l'état
## (« Blessé »). Un mort est « mort », un personnage à 0 PV « inconscient ».
static func health_text(combatant: Combatant, exact: bool) -> String:
	if combatant.is_dead:
		return "mort"
	if combatant.knocked_out:
		return "assommé"
	if not exact:
		return HEALTH_STATUS_NAMES[HealthStatus.of_combatant(combatant)]
	var line := "%s %d / %d" % [HIT_POINTS, combatant.hp, combatant.definition.max_hp]
	if combatant.is_down():
		line += " · inconscient"
	return line


## Titre de la bulle d'un combattant : « Gobelin guerrier · CA 15 ».
static func unit_title(combatant: Combatant, is_enemy: bool) -> String:
	var color := Palette.DANGER if is_enemy else Palette.ALLY
	return "%s · %s %d" % [colored("[b]%s[/b]" % combatant.display_name, color), ARMOR_CLASS, combatant.armor_class()]


## Corps de la bulle d'un combattant : PV ou état, distance, effets, jets
## contre la mort s'il est mourant.
static func unit_body(combatant: Combatant, effect_ids: Array[StringName], distance: int, exact: bool) -> String:
	var lines: PackedStringArray = []
	var first := health_text(combatant, exact)
	if distance > 0:
		first += " · %s" % ("au contact" if distance == 1 else "à %s" % squares(distance))
	lines.append(first)
	if not effect_ids.is_empty():
		var names: PackedStringArray = []
		for id in effect_ids:
			names.append(effect_name(id))
		lines.append(colored(", ".join(names), Palette.EFFECT))
	if combatant.is_dying():
		lines.append(death_saves_line(combatant))
	return "\n".join(lines)


## Prévision d'une attaque, d'après le moteur, en lignes courtes :
## « 55 % pour toucher · 9 à 15 dégâts », puis ce qui la modifie.
static func attack_tooltip(weapon: WeaponDef, estimate: AttackEstimate, off_hand: bool) -> String:
	var lines: PackedStringArray = []
	lines.append(colored((OFF_HAND_HINT if off_hand else "") + weapon.display_name, Palette.MUTED))
	(
		lines
		. append(
			(
				"%s pour toucher · %s dégâts"
				% [
					colored("[b]%s[/b]" % percent(estimate.hit_chance), Palette.GOLD),
					_range_text(estimate.damage_min, estimate.damage_max),
				]
			)
		)
	)
	if estimate.critical_chance >= estimate.hit_chance and estimate.hit_chance > 0.0:
		lines.append(TOOLTIP_ALWAYS_CRITICAL)
	if estimate.graze_damage > 0:
		lines.append("Graze : %d si raté" % estimate.graze_damage)
	if estimate.sneak_attack:
		lines.append(colored("★ %s comprise" % SNEAK_ATTACK, Palette.GOLD))
	if estimate.cover_bonus > 0:
		lines.append(colored("▼ Abri partiel : +%d %s" % [estimate.cover_bonus, ARMOR_CLASS], Palette.DANGER))
	var advantage := estimate.advantage
	if advantage != null:
		if not advantage.advantages.is_empty():
			lines.append(colored("▲ Avantage : %s" % _reasons(advantage.advantages), Palette.HEAL))
		if not advantage.disadvantages.is_empty():
			lines.append(colored("▼ Désavantage : %s" % _reasons(advantage.disadvantages), Palette.DANGER))
		if not advantage.advantages.is_empty() and not advantage.disadvantages.is_empty():
			lines.append(TOOLTIP_CANCELLED)
	return "\n".join(lines)


## Ligne d'alerte : le trajet provoque une attaque d'opportunité.
static func opportunity_warning(attackers: Array[Combatant]) -> String:
	var names: PackedStringArray = []
	for attacker in attackers:
		names.append(attacker.display_name)
	return colored("▼ Attaque d'opportunité de %s (Se désengager l'évite)." % ", ".join(names), Palette.DANGER)


## Ligne d'erreur dans la bulle : la raison d'un refus.
static func refusal(code: StringName) -> String:
	return colored(reason(code), Palette.DANGER)


static func terrain_title(terrain: CellInfo.Terrain) -> String:
	return colored("[b]%s[/b]" % TERRAIN_NAMES[terrain], Palette.TERRAIN)


static func terrain_rule(terrain: CellInfo.Terrain) -> String:
	return TERRAIN_RULES[terrain]


# --- Panneau d'actions ---------------------------------------------------------


## « Déplacement 4 / 6 ».
static func budget_movement(left: int, speed: int) -> String:
	return "%s %d / %d" % [MOVEMENT, left, speed]


## Titre de la bulle d'un bouton : « Foncer · Action ».
static func action_tip_title(name: String, cost: String, color: Color) -> String:
	return "%s · %s" % [colored("[b]%s[/b]" % name, Palette.GOLD), colored(cost, color)]


static func preview_dash(left: int, extended: int) -> String:
	return "Portée : %s → %s." % [squares(left), squares(extended)]


static func preview_disengage(threatening: Array[Combatant]) -> String:
	if threatening.is_empty():
		return PREVIEW_NO_THREAT
	return "Plus d'attaque d'opportunité de : %s." % _names(threatening)


static func preview_dodge(seeing: Array[Combatant]) -> String:
	if seeing.is_empty():
		return "Aucun ennemi ne vous voit : Esquiver ne servirait à rien d'ici."
	return "%s : %s attaquera avec le désavantage." % [_names(seeing), "chacun" if seeing.size() > 1 else "il"]


static func preview_hide_seen(seeing: Array[Combatant]) -> String:
	return "Ici, vous êtes vu par : %s." % _names(seeing)


static func preview_search(hidden_count: int) -> String:
	if hidden_count == 0:
		return PREVIEW_NO_HIDDEN
	return "%d ennemi%s caché%s." % [hidden_count, "s" if hidden_count > 1 else "", "s" if hidden_count > 1 else ""]


static func preview_stand_up(cost_squares: int) -> String:
	return "Coûte %s de déplacement." % squares(cost_squares)


static func _names(combatants: Array[Combatant]) -> String:
	var names: PackedStringArray = []
	for combatant in combatants:
		names.append(combatant.display_name)
	return ", ".join(names)


# --- Fiche au clic droit et vue tactique -----------------------------------


## Traits d'une fiche, dans un ordre stable : style de combat, dons, traits,
## puis capacités de classe.
static func traits_of(definition: CharacterDef) -> Array[StringName]:
	var found: Array[StringName] = []
	if not definition.fighting_style.is_empty():
		found.append(definition.fighting_style)
	found.append_array(definition.feats)
	found.append_array(definition.traits)
	if not definition.sneak_attack_dice.is_empty():
		found.append(SNEAK_ATTACK_TRAIT)
	if definition.second_wind_uses > 0:
		found.append(SECOND_WIND_TRAIT)
	if definition.heroic_inspiration:
		found.append(HEROIC_INSPIRATION_TRAIT)
	if not definition.advantage_damage_dice.is_empty():
		found.append(ADVANTAGE_DAMAGE_TRAIT)
	return found


## « Attaque sournoise (1d6) : une fois par tour… ».
static func trait_line(definition: CharacterDef, id: StringName) -> String:
	var name: String = TRAIT_NAMES.get(id, str(id))
	if id == SNEAK_ATTACK_TRAIT:
		name += " (%s)" % definition.sneak_attack_dice
	elif id == ADVANTAGE_DAMAGE_TRAIT:
		name += " (+%s)" % definition.advantage_damage_dice
	return "%s : %s" % [colored(name, Palette.GOLD), TRAIT_DESCRIPTIONS.get(id, "")]


## Fiche complète d'un combattant, en BBCode : PV ou état, CA, vitesse,
## initiative ; effets expliqués ; attaques ; traits ; ressources.
## `known` : PV exacts, attaques et capacités affichés (toujours pour un
## personnage ; pour un monstre, une fois étudié). Sinon, la fiche ne montre
## que ce qui se voit : son état, sa CA, ses armes.
static func combatant_sheet(combatant: Combatant, state: CombatState, is_enemy: bool, known: bool) -> String:
	var lines: PackedStringArray = []
	(
		lines
		. append(
			(
				"%s  %s"
				% [
					colored("[b]%s[/b]" % combatant.display_name, Palette.DANGER if is_enemy else Palette.ALLY),
					colored("(%s)" % (SHEET_ENEMY if is_enemy else SHEET_ALLY), Palette.MUTED),
				]
			)
		)
	)
	(
		lines
		. append(
			(
				"%s · %s %d · Vitesse %s · Initiative %d"
				% [
					health_text(combatant, known),
					ARMOR_CLASS,
					combatant.armor_class(),
					squares(state.speed_in_squares(combatant)) if not combatant.is_down() else "0",
					_initiative_of(combatant, state),
				]
			)
		)
	)
	var effects := Effects.effects_on(state, combatant)
	if not effects.is_empty() or (combatant.is_down() and not combatant.is_dead):
		lines.append("")
		lines.append(colored("[b]%s[/b]" % SHEET_EFFECTS, Palette.GOLD))
		if combatant.knocked_out:
			lines.append("• " + SHEET_KNOCKED_OUT)
		elif combatant.is_down() and not combatant.is_dead:
			lines.append("• " + SHEET_DOWN)
		for id in effects:
			lines.append("• %s : %s" % [colored(effect_name(id), Palette.EFFECT), EFFECT_DESCRIPTIONS.get(id, "")])
	lines.append("")
	lines.append(colored("[b]%s[/b]" % SHEET_ATTACKS, Palette.GOLD))
	if not known:
		var names: PackedStringArray = []
		for weapon in combatant.weapons:
			if weapon.is_weapon():
				names.append(weapon.display_name)
		lines.append("• " + ", ".join(names))
		lines.append("")
		lines.append(colored(SHEET_UNKNOWN, Palette.MUTED))
		return "\n".join(lines)
	for weapon in combatant.weapons:
		if not weapon.is_weapon():
			continue
		var detail := weapon_tooltip(combatant, weapon).split("\n")
		lines.append("• " + detail[0])
		for i in range(1, detail.size()):
			lines.append("   " + colored(detail[i], Palette.MUTED))
	var skills := skills_line(combatant.definition)
	if not skills.is_empty():
		lines.append("")
		lines.append("%s : %s" % [colored("[b]%s[/b]" % SHEET_SKILLS, Palette.GOLD), skills])
	var traits := traits_of(combatant.definition)
	if not traits.is_empty():
		lines.append("")
		lines.append(colored("[b]%s[/b]" % SHEET_TRAITS, Palette.GOLD))
		for id in traits:
			lines.append("• " + trait_line(combatant.definition, id))
	if not is_enemy:
		var resources := resources_line(combatant)
		if not resources.is_empty():
			lines.append("")
			lines.append("%s : %s" % [colored("[b]%s[/b]" % SHEET_RESOURCES, Palette.GOLD), resources])
	return "\n".join(lines)


## Étiquette d'un pion en vue tactique : « Sbire 1 · En sang ».
static func tactical_label(combatant: Combatant, exact: bool) -> String:
	var name := (
		combatant.definition.short_name if not combatant.definition.short_name.is_empty() else combatant.display_name
	)
	if combatant.number > 0:
		name += " %d" % combatant.number
	var health := health_text(combatant, exact).replace(HIT_POINTS + " ", "")
	return "%s · %s" % [name, health]


# --- Journal de combat ---------------------------------------------------------


static func initiative_line(entries: Array[InitiativeEntry]) -> String:
	var parts: PackedStringArray = []
	for entry in entries:
		var roll := str(entry.d20)
		if entry.roll.rolls.size() > 1:
			var why := "caché, avantage" if entry.roll.mode == Dice.RollMode.ADVANTAGE else "surpris, désavantage"
			roll = "%d [%s ; %s]" % [entry.d20, ", ".join(entry.roll.rolls.map(str)), why]
		if entry.roll.luck_rerolls > 0:
			roll += LUCK_NOTE
		if entry.swapped:
			parts.append("%s %d (échange Alert)" % [entry.combatant.display_name, entry.total])
		else:
			parts.append("%s %d (%s %s)" % [entry.combatant.display_name, entry.total, roll, signed(entry.bonus)])
	return "Initiative : %s." % ", ".join(parts)


## Question d'Alert, juste après l'initiative.
static func initiative_swap_prompt(decider: Combatant, ally: Combatant, state: CombatState) -> String:
	return (
		"Échanger votre initiative (%d) avec celle de %s (%d) ? (Alert)"
		% [
			_initiative_of(decider, state),
			ally.display_name,
			_initiative_of(ally, state),
		]
	)


static func _initiative_of(combatant: Combatant, state: CombatState) -> int:
	for entry in state.initiative:
		if entry.combatant == combatant:
			return entry.total
	return 0


static func initiative_swapped_line(event: InitiativeSwappedEvent) -> String:
	return "Alert : %s échange son initiative avec %s." % [event.combatant.display_name, event.ally.display_name]


static func turn_line(event: TurnStartedEvent) -> String:
	return "Tour de %s" % event.combatant.display_name


static func move_line(event: MovedEvent) -> String:
	if event.pushed:
		return "%s est repoussé d'une case." % event.combatant.display_name
	if event.forced:
		return "%s est traîné de %s." % [event.combatant.display_name, squares(event.path.size())]
	return "%s se déplace de %s." % [event.combatant.display_name, squares(event.path.size())]


## « Guerrier tente d'agripper Gobelin guerrier : Dextérité 5 + 2 = 7
## contre DD 13, raté. »
static func saving_throw_line(event: SavingThrowEvent) -> String:
	var verb := "d'agripper" if event.cause == UnarmedStrikeAction.GRAPPLE_CAUSE else "de pousser"
	var head := "%s tente %s %s" % [event.source.display_name, verb, event.combatant.display_name]
	if event.auto_failed:
		return "%s : inconscient, sa sauvegarde échoue d'office." % head
	var roll := str(event.roll.natural)
	if event.roll.rolls.size() > 1:
		roll = "%d [%s]" % [event.roll.natural, ", ".join(event.roll.rolls.map(str))]
	if event.lucky:
		roll += LUCK_NOTE
	return (
		"%s : sauvegarde de %s %s %s = %d contre DD %d, %s."
		% [
			head,
			SAVE_NAMES[event.ability],
			roll,
			signed(event.bonus),
			event.total(),
			event.dc,
			"réussie" if event.success else "ratée",
		]
	)


## « Gobelin guerrier tente de se libérer : Acrobaties 11 + 2 = 13 contre
## DD 13, réussi. »
static func escape_line(event: EscapeAttemptedEvent) -> String:
	var roll := str(event.roll.natural) + (LUCK_NOTE if event.lucky else "")
	var outcome := "il se libère" if event.success else "raté"
	return (
		"%s tente de se libérer de %s : %s %s %s = %d contre DD %d, %s."
		% [
			event.combatant.display_name,
			event.grappler.display_name,
			SKILL_NAMES[event.skill],
			roll,
			signed(event.bonus),
			event.total(),
			event.dc,
			outcome,
		]
	)


## Fin d'une prise. Vide quand la cible s'est libérée : la ligne de sa
## tentative le dit déjà.
static func grapple_ended_line(event: GrappleEndedEvent) -> String:
	var target := event.target.display_name
	var grappler := event.grappler.display_name
	match event.reason:
		GrappleEndedEvent.RELEASED:
			return "%s lâche prise : %s n'est plus agrippé." % [grappler, target]
		GrappleEndedEvent.GRAPPLER_DOWN:
			return "%s, hors de combat, lâche %s." % [grappler, target]
		GrappleEndedEvent.DISTANCE:
			return "%s n'est plus à portée de %s : il n'est plus agrippé." % [target, grappler]
	return ""


## Ligne principale du journal : qui attaque, avec quoi, et le résultat.
## Exemple : « Gobelin guerrier attaque (Cimeterre) : touché, 5 dégâts
## tranchants ». Le détail des jets suit sur une ligne à part.
static func attack_summary(result: AttackResult) -> String:
	var verb := "attaque"
	if result.advantage != null and result.advantage.disadvantages.has(AdvantageResolver.TARGET_UNSEEN):
		verb = "attaque à l'aveugle"
	elif result.is_opportunity:
		verb = "attaque d'opportunité"
	elif result.off_hand:
		verb = "attaque de la main libre"
	elif result.readied:
		verb = "attaque préparée"
	elif result.is_ranged:
		verb = "lance" if result.weapon.has_property(WeaponDef.THROWN) else "tire"
	var outcome := "raté"
	if result.d20.is_natural_1():
		outcome = "1 naturel, raté"
	elif result.is_hit:
		var hit := "touché"
		if result.is_critical:
			hit = (
				"20 naturel, coup critique"
				if result.d20.is_natural_20()
				else "coup critique (cible inconsciente au contact)"
			)
		outcome = "%s, %d dégâts %s" % [hit, result.damage, damage_type(result.damage_type)]
	return "%s %s (%s) : %s" % [result.attacker.display_name, verb, result.weapon.display_name, outcome]


## Détail des jets d'une attaque : « 14 + 4 = 18 contre CA 16 ; 1d6+2 : 3 + 2 ».
static func attack_detail(result: AttackResult) -> String:
	var roll := str(result.d20.natural)
	if result.d20.rolls.size() > 1:
		roll = "%d [%s]" % [result.d20.natural, ", ".join(result.d20.rolls.map(str))]
	if result.d20.luck_rerolls > 0:
		roll += LUCK_NOTE
	var line := (
		"%s %s = %d contre %s %d"
		% [roll, signed(result.attack_bonus), result.attack_total, ARMOR_CLASS, result.target_armor_class]
	)
	if result.cover_bonus > 0:
		line += " (%s)" % cover_text(result.cover_bonus)
	if result.is_hit:
		line += " ; %s" % _damage_detail(result.damage_roll)
		if result.discarded_damage_roll != null:
			line += " ; meilleur de deux jets, l'autre faisait %d" % result.discarded_damage_roll.total
		if result.advantage_damage_roll != null:
			line += " ; avec l'avantage, %s" % _damage_detail(result.advantage_damage_roll)
		if result.sneak_attack_roll != null:
			line += " ; %s, %s" % [SNEAK_ATTACK, _damage_detail(result.sneak_attack_roll)]
	return line + _advantage_detail(result.advantage)


# « (désavantage : la cible esquive) », vide sans avantage ni désavantage.
static func _advantage_detail(advantage: AdvantageResult) -> String:
	if advantage == null:
		return ""
	var parts: PackedStringArray = []
	if not advantage.advantages.is_empty():
		parts.append("avantage : %s" % _reasons(advantage.advantages))
	if not advantage.disadvantages.is_empty():
		parts.append("désavantage : %s" % _reasons(advantage.disadvantages))
	if parts.is_empty():
		return ""
	var cancelled := " ; ils s'annulent" if parts.size() == 2 else ""
	return " (%s%s)" % [" ; ".join(parts), cancelled]


static func _reasons(codes: Array[StringName]) -> String:
	var texts: PackedStringArray = []
	for code in codes:
		texts.append(ADVANTAGE_REASONS.get(code, str(code)))
	return ", ".join(texts)


static func action_line(event: ActionTakenEvent) -> String:
	var line: String = ACTION_LOG[event.action] % event.combatant.display_name
	if event.bonus_action:
		line += " (Nimble Escape, action bonus)"
	return line


## « Gobelin guerrier se cache (Nimble Escape). » Le total du jet reste
## secret tant qu'on ne l'a pas trouvé : c'est le DD pour le trouver.
static func hide_line(event: HideAttemptedEvent) -> String:
	var name := event.combatant.display_name
	var how := " (Nimble Escape)" if event.bonus_action else ""
	if event.success:
		return "%s se cache%s : invisible tant qu'on ne l'a pas trouvé." % [name, how]
	return (
		"%s tente de se cacher%s : Discrétion %d%s %s = %d contre DD %d, raté."
		% [
			name,
			how,
			event.d20,
			LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total,
			Stealth.HIDE_DC,
		]
	)


static func revealed_line(event: RevealedEvent) -> String:
	var name := event.combatant.display_name
	var observer := event.observer.display_name if event.observer != null else ""
	match event.reason:
		RevealedEvent.ATTACKED:
			return "%s sort de sa cachette pour attaquer !" % name
		RevealedEvent.SEEN:
			return "%s voit %s à découvert : il n'est plus caché." % [observer, name]
		RevealedEvent.NOTICED:
			return "%s remarque %s qui se faufile (Perception passive) : il n'est plus caché." % [observer, name]
		RevealedEvent.BUMPED:
			return "%s heurte %s, caché sur son chemin !" % [observer, name]
	return "%s est trouvé : il n'est plus caché." % name


## « Roublard étudie Gobelin guerrier 1 (Arcanes 9 + 1 = 10 contre DD 10) :
## il connaît désormais les gobelins guerriers. »
static func studied_line(event: StudiedEvent) -> String:
	var roll := (
		"%s %d%s %s = %d contre DD %d"
		% [
			SKILL_NAMES.get(event.skill, str(event.skill)),
			event.d20,
			LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total,
			event.dc
		]
	)
	if event.success:
		return (
			"%s étudie %s (%s) : sa fiche est désormais connue (%s)."
			% [event.combatant.display_name, event.target.display_name, roll, event.target.definition.display_name]
		)
	return "%s étudie %s (%s) : rien ne lui revient." % [event.combatant.display_name, event.target.display_name, roll]


## « Roublard persuade Gobelin guerrier 1 de se rendre (Persuasion 14 + 2
## = 16 contre DD 15, désavantage) : il quitte le combat. »
static func influenced_line(event: InfluencedEvent) -> String:
	var roll := (
		"%s %d%s %s = %d contre DD %d, désavantage"
		% [
			SKILL_NAMES.get(event.skill, str(event.skill)),
			event.d20,
			LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total,
			event.dc
		]
	)
	var name := event.target.display_name
	if event.skill == CharacterDef.INTIMIDATION:
		if event.success:
			return "%s intimide %s (%s) : il s'enfuit et quitte le combat." % [event.combatant.display_name, name, roll]
		return "%s tente d'intimider %s (%s) : il tient bon." % [event.combatant.display_name, name, roll]
	if event.success:
		return "%s persuade %s de se rendre (%s) : il quitte le combat." % [event.combatant.display_name, name, roll]
	return "%s tente de persuader %s de se rendre (%s) : il refuse." % [event.combatant.display_name, name, roll]


## « Roublard lance Projectile magique (baguette, 2 charges) : Gobelin 1
## 3 + 5, Gobelin 2 4 + 2. Reste 5 charges. »
static func magic_missile_line(event: MagicMissileEvent) -> String:
	var per_target: Dictionary[Combatant, PackedStringArray] = {}
	for i in event.targets.size():
		var target := event.targets[i]
		if not per_target.has(target):
			per_target[target] = PackedStringArray()
		per_target[target].append(str(event.dart_damage[i]))
	var hits: PackedStringArray = []
	for target: Combatant in per_target:
		hits.append("%s %s" % [target.short_name(), " + ".join(per_target[target])])
	var line := (
		"%s lance Projectile magique (%s, %s, %s) : %s. Reste %s."
		% [
			event.combatant.display_name,
			event.item.short_name.to_lower(),
			_count(event.charges, "charge"),
			_count(event.targets.size(), "fléchette"),
			", ".join(hits),
			_count(event.charges_left, "charge"),
		]
	)
	if event.last_charge_roll > 0 and not event.destroyed:
		line += " Dernière charge : d20 = %d, la baguette tient bon." % event.last_charge_roll
	return line


static func wand_crumbled_line(event: MagicMissileEvent) -> String:
	return "Dernière charge : d20 = 1, la %s tombe en poussière." % event.item.short_name.to_lower()


## Magie préparée : les charges partent tout de suite, le sort est gardé.
static func charges_spent_line(event: ChargesSpentEvent) -> String:
	var line := (
		"%s lance Projectile magique et le garde (%s de la %s ; reste %s) : Concentration jusqu'à son prochain tour."
		% [
			event.combatant.display_name,
			_count(event.charges, "charge"),
			event.item.short_name.to_lower(),
			_count(event.charges_left, "charge"),
		]
	)
	if event.destroyed:
		line += " Dernière charge : d20 = 1, la %s tombe en poussière." % event.item.short_name.to_lower()
	elif event.last_charge_roll > 0:
		line += (
			" Dernière charge : d20 = %d, la %s tient bon." % [event.last_charge_roll, event.item.short_name.to_lower()]
		)
	return line


## « Roublard garde sa Concentration (Constitution 9 + 2 = 11 contre DD 10). »
static func concentration_save_line(event: ConcentrationSaveEvent) -> String:
	var roll := (
		"Constitution %d%s %s = %d contre DD %d"
		% [event.d20, LUCK_NOTE if event.lucky else "", signed(event.bonus), event.total, event.dc]
	)
	if event.success:
		return "%s garde sa Concentration (%s)." % [event.combatant.display_name, roll]
	return "%s perd sa Concentration (%s)." % [event.combatant.display_name, roll]


static func concentration_lost_line(event: ConcentrationLostEvent) -> String:
	if event.reason == ConcentrationLostEvent.DOWN:
		return "%s tombe : sa Concentration cesse, le sort préparé se dissipe." % event.combatant.display_name
	return "Le sort préparé de %s se dissipe." % event.combatant.display_name


## Magie : le nombre de charges, dans la barre.
static func magic_charges_option(charges: int, darts: int) -> String:
	return "%s : %s" % [_count(charges, "charge"), _count(darts, "fléchette")]


static func magic_prompt(left: int) -> String:
	return "Projectile magique : combien de charges ? (il en reste %d)" % left


## Visée des fléchettes : « Projectile magique : fléchette 2 / 4, cliquez
## une cible (Gobelin 1) ; clic ailleurs pour annuler. »
## Sort préparé, au déclencheur : « fléchette 1 / 3, cliquez une cible ;
## clic droit pour garder le sort ».
static func readied_magic_hint(targets: Array[Combatant], darts: int) -> String:
	var chosen: PackedStringArray = []
	for target in targets:
		chosen.append(target.short_name())
	var so_far := " (%s)" % ", ".join(chosen) if not chosen.is_empty() else ""
	return (
		"Projectile magique préparé : fléchette %d / %d, cliquez une cible%s ; clic droit pour garder le sort."
		% [targets.size() + 1, darts, so_far]
	)


static func magic_aim_hint(targets: Array[Combatant], darts: int) -> String:
	var chosen: PackedStringArray = []
	for target in targets:
		chosen.append(target.short_name())
	var so_far := " (%s)" % ", ".join(chosen) if not chosen.is_empty() else ""
	return (
		"Projectile magique : fléchette %d / %d, cliquez une cible%s ; clic ailleurs pour annuler."
		% [targets.size() + 1, darts, so_far]
	)


## Question d'Influencer : la façon.
static func influence_prompt(target: Combatant) -> String:
	return "Influencer %s : comment ?" % target.display_name


static func search_line(event: SearchedEvent) -> String:
	var name := event.combatant.display_name
	var roll := (
		"Perception %d%s %s = %d" % [event.d20, LUCK_NOTE if event.lucky else "", signed(event.bonus), event.total]
	)
	if event.found.is_empty():
		return "%s cherche (%s) : rien." % [name, roll]
	var found: PackedStringArray = []
	for i in event.found.size():
		found.append("%s (Discrétion %d)" % [event.found[i].display_name, event.found_dcs[i]])
	return "%s cherche (%s) et trouve %s." % [name, roll, ", ".join(found)]


static func empty_cell_attack_line(event: AttackedEmptyCellEvent) -> String:
	return (
		"%s attaque à l'aveugle (%s) : il n'y a personne, raté."
		% [event.attacker.display_name, event.weapon.display_name]
	)


static func death_save_line(event: DeathSaveEvent) -> String:
	var name := event.combatant.display_name
	var tally := "%s, %s" % [_count(event.successes, "réussite"), _count(event.failures, "échec")]
	if event.natural == 0:
		var hit := "deux échecs (coup critique)" if event.critical else "un échec"
		return "%s est frappé à 0 PV : %s aux jets contre la mort (%s)." % [name, hit, tally]
	if event.revived:
		return "Jet contre la mort de %s : 20 naturel ! Il reprend connaissance avec 1 PV, toujours à terre." % name
	var outcome := "réussite"
	if event.natural == 1:
		outcome = "1 naturel, deux échecs"
	elif event.natural < HitPoints.DEATH_SAVE_DC:
		outcome = "échec"
	return (
		"Jet contre la mort de %s : %d%s, %s (%s)."
		% [name, event.natural, LUCK_NOTE if event.lucky else "", outcome, tally]
	)


static func stabilized_line(event: CombatantStabilizedEvent) -> String:
	return "Trois réussites : %s est stabilisé, mais reste inconscient." % event.combatant.display_name


## « Guerrier soigne Roublard (Médecine 9 + 1 = 10 contre DD 10) : stabilisé. »
static func stabilize_line(event: StabilizeAttemptedEvent) -> String:
	return (
		"%s soigne %s (Médecine %d%s %s = %d contre DD %d) : %s"
		% [
			event.helper.display_name,
			event.patient.display_name,
			event.d20,
			LUCK_NOTE if event.lucky else "",
			signed(event.bonus),
			event.total,
			HelpAction.STABILIZE_DC,
			"stabilisé, il ne fait plus de jets contre la mort." if event.success else "raté, il est toujours mourant.",
		]
	)


## Aide au survol d'un allié mourant au contact.
static func stabilize_hint(helper: Combatant, patient: Combatant) -> String:
	var bonus := helper.definition.skill_bonus(CharacterDef.MEDICINE)
	var chance := clampf((21.0 - (HelpAction.STABILIZE_DC - bonus)) / 20.0, 0.05, 1.0)
	return (
		"Stabiliser %s (action Aider) : Médecine %s contre DD %d, %s de réussite."
		% [
			patient.display_name,
			signed(bonus),
			HelpAction.STABILIZE_DC,
			percent(chance),
		]
	)


## Repos court : « Repos court : le Guerrier panse ses plaies (dé de vie 6
## + 2 : +8 PV) et retrouve un Second souffle. »
static func short_rest_line(name: String, result: ShortRestResult) -> String:
	var parts: PackedStringArray = []
	if result.hit_die_roll > 0:
		parts.append("panse ses plaies (dé de vie %d, +%d PV)" % [result.hit_die_roll, result.healed])
	if result.second_wind_regained:
		parts.append("retrouve une utilisation de %s" % SECOND_WIND)
	if parts.is_empty():
		return "Repos court : %s n'a besoin de rien." % name
	return "Repos court : %s %s." % [name, " et ".join(parts)]


static func recovered_line(event: CombatantRecoveredEvent) -> String:
	return (
		"%s, stabilisé, reprend connaissance au bout de %d heure%s, à 1 PV."
		% [
			event.combatant.display_name,
			event.hours,
			"s" if event.hours > 1 else "",
		]
	)


static func knocked_out_line(event: CombatantKnockedOutEvent) -> String:
	return (
		"%s est assommé : à 1 PV, inconscient, il ne se relèvera pas avant la fin du combat."
		% event.combatant.display_name
	)


## Plus d'ennemi debout, des mourants à stabiliser.
static func aftermath_line(event: AftermathStartedEvent) -> String:
	var names: PackedStringArray = []
	for member in event.dying:
		names.append(member.display_name)
	return (
		"Plus d'ennemi debout, mais %s se meurt : stabilisez-le (Aider, Médecine DD 10) avant ses trois échecs."
		% ", ".join(names)
	)


static func died_line(event: CombatantDiedEvent) -> String:
	return DEATH_CAUSES[event.cause] % event.combatant.display_name


static func effect_applied_line(event: EffectAppliedEvent) -> String:
	return EFFECT_APPLIED_LOG[event.effect_id] % event.combatant.display_name


## Ligne du journal pour des dégâts sans jet propre (Graze). Les dégâts
## d'une attaque qui touche sont déjà sur la ligne de l'attaque.
static func graze_line(event: DamageDealtEvent) -> String:
	return (
		"Graze : %s subit quand même %d dégâts %s."
		% [event.target.display_name, event.amount, damage_type(event.damage_type)]
	)


static func healed_line(event: HealedEvent) -> String:
	return (
		"%s reprend son souffle : +%d PV (%s), %d PV."
		% [
			event.combatant.display_name,
			event.amount,
			_damage_detail(event.roll),
			event.hp_after,
		]
	)


static func inspiration_used_line(event: InspirationUsedEvent) -> String:
	return (
		"%s dépense son %s : le %d devient %d."
		% [
			event.combatant.display_name,
			HEROIC_INSPIRATION.to_lower(),
			event.old_value,
			event.new_value,
		]
	)


## « Roublard aide Guerrier : avantage à son prochain test de Perception. »
static func assist_given_line(event: AssistGivenEvent) -> String:
	return (
		"%s aide %s : avantage à son prochain test de %s."
		% [event.helper.display_name, event.ally.display_name, SKILL_NAMES.get(event.skill, str(event.skill))]
	)


## « Guerrier, aidé par Roublard : avantage en Perception. »
static func check_assisted_line(event: CheckAssistedEvent) -> String:
	return (
		"%s, aidé par %s : avantage en %s."
		% [event.combatant.display_name, event.helper.display_name, SKILL_NAMES.get(event.skill, str(event.skill))]
	)


## Question de l'action Aider sur un allié debout : la compétence.
static func assist_prompt(ally: Combatant) -> String:
	return "Aider %s : avec quelle compétence ?" % ally.display_name


static func effect_ended_line(event: EffectEndedEvent) -> String:
	return EFFECT_ENDED_LOG[event.effect_id] % event.combatant.display_name


static func reaction_triggered_line(event: ReactionTriggeredEvent) -> String:
	return "%s quitte l'allonge de %s." % [event.mover.display_name, event.reactor.display_name]


static func reaction_declined_line(event: ReactionDeclinedEvent) -> String:
	return "%s laisse passer %s." % [event.reactor.display_name, event.mover.display_name]


static func downed_line(combatant: Combatant) -> String:
	return "%s tombe à 0 PV : inconscient et à terre." % combatant.display_name


static func end_line(winner: Combatant.Side) -> String:
	return "%s !" % (VICTORY if winner == Combatant.Side.PLAYER else DEFEAT)


# « 2d6+3 : 4 + 2 + 3 », et « 1→3 » pour un dé relevé par Great Weapon
# Fighting. Sans dé (frappe à mains nues) : « 1 + Force : 4 ».
static func _damage_detail(roll: DiceRoll) -> String:
	if roll.rolls.is_empty():
		return "1 + Force : %d" % roll.total
	var terms: PackedStringArray = []
	for i in roll.rolls.size():
		var value := roll.rolls[i]
		var natural := roll.natural_rolls[i]
		terms.append(str(value) if value == natural else "%d→%d" % [natural, value])
	var text := "%s : %s" % [roll.expression, " + ".join(terms)]
	if roll.modifier > 0:
		text += " + %d" % roll.modifier
	elif roll.modifier < 0:
		text += " − %d" % -roll.modifier
	return text


## Bonus avec son signe : « + 4 » ou « − 1 ».
static func signed(value: int) -> String:
	return "+ %d" % value if value >= 0 else "− %d" % -value
