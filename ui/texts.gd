# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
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
	InteractAction.PICK_UP_ID: "Ramasser",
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
	InteractAction.PICK_UP_ID: "Ramasser une arme à portée de main. Gratuit une fois par tour, puis une action.",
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
	InteractAction.PICK_UP_ID: COST_FREE,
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
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[InteractAction.PICK_UP_ID]),
		(
			"%s une arme à portée, sinon %s"
			% [ACTION_NAMES[InteractAction.PICK_UP_ID], ACTION_NAMES[InteractAction.ID].to_lower()]
		)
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


static func reason(code: StringName) -> String:
	return REASONS.get(code, str(code))


static func damage_type(type: DamageType.Type) -> String:
	return DAMAGE_TYPES[type]


static func action_name(kind: StringName) -> String:
	return ACTION_NAMES[kind]


static func effect_name(id: StringName) -> String:
	return EFFECT_NAMES.get(id, str(id))


static func squares(count: int) -> String:
	return "%d case%s" % [count, "" if count <= 1 else "s"]


## « 55 % ».
static func percent(chance: float) -> String:
	return "%d %%" % roundi(chance * 100.0)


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
		lines.append(HudTexts.death_saves_line(combatant))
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
					HudTexts.range_text(estimate.damage_min, estimate.damage_max),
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
			lines.append(colored("▲ Avantage : %s" % LogTexts.reasons(advantage.advantages), Palette.HEAL))
		if not advantage.disadvantages.is_empty():
			lines.append(colored("▼ Désavantage : %s" % LogTexts.reasons(advantage.disadvantages), Palette.DANGER))
		if not advantage.advantages.is_empty() and not advantage.disadvantages.is_empty():
			lines.append(TOOLTIP_CANCELLED)
	return "\n".join(lines)

# --- Panneau d'actions ---------------------------------------------------------

# --- Fiche au clic droit et vue tactique -----------------------------------

# --- Journal de combat ---------------------------------------------------------

# « (désavantage : la cible esquive) », vide sans avantage ni désavantage.

# « 2d6+3 : 4 + 2 + 3 », et « 1→3 » pour un dé relevé par Great Weapon
# Fighting. Sans dé (frappe à mains nues) : « 1 + Force : 4 ».
