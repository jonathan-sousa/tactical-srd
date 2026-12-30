# Phrases du jeu : une ligne par texte, même au-delà de 120 caractères.
# gdlint: disable=max-line-length
## Tous les textes affichés par l'interface de combat, au même endroit pour
## faciliter une traduction plus tard. Le moteur ne produit que des codes et
## des nombres ; c'est ici qu'ils deviennent des phrases.
class_name Texts
extends RefCounted

const END_TURN := "Fin de tour"
## Touche de « Fin de tour », dans son badge.
const END_TURN_KEY := "Espace"
## Touche de retour d'une question dans le menu, dans son badge.
const ESCAPE_KEY := "Échap"
const CHOICE_CANCEL := "Annuler"
const CHOICE_BACK := "Retour"
const HIT_POINTS := "PV"
const ARMOR_CLASS := "CA"
const MOVEMENT := "Déplacement"
const SECOND_WIND := "Second souffle"
const HEROIC_INSPIRATION := "Inspiration héroïque"
const LUCK_NOTE := " (Chance : 1 relancé)"
const OFF_HAND_HINT := "Main libre (action bonus) : "
## L'attaque de la main libre faite dans l'action Attaque (maîtrise Nick).
const OFF_HAND_NICK_HINT := "Main libre (Nick, sans action bonus) : "
const HELP_ARMED_HINT := "Aider : cliquez un ennemi ou un allié mourant au contact, ou un allié en vue (clic ailleurs pour annuler)."
const DEATH_SAVES := "Jets contre la mort"
const UNCONSCIOUS_TURN := "Inconscient : jet contre la mort au début de chaque tour."
const PARALYZED_TURN := "Paralysé : il ne peut rien faire ce tour-ci, puis refait sa sauvegarde."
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
## Choix de la campagne, après « Nouvelle partie ».
const CHOOSE_CAMPAIGN := "Quelle histoire ?"
const NEW_GAME_CONFIRM_TITLE := "Nouvelle partie"
const NEW_GAME_CONFIRM := "Commencer une nouvelle partie ?\nLa progression actuelle sera perdue."
const CANCEL := "Annuler"
const PAUSE := "Pause"
## Aides de jeu (HandoutsPanel) : la ligne du menu pause, le bouton du
## récit, le titre du panneau et sa fermeture.
const HANDOUTS := "Documents"
const HANDOUTS_BUTTON := "Documents (D)"
const HANDOUTS_CLOSE := "Fermer (D)"
const CONTROLS := "Commandes"
const CONTROLS_TITLE := "Commandes du combat"
const RESUME := "Reprendre"
const BACK_TO_MENU := "Retour au menu"
const COMBAT_RESTARTS := "Le combat en cours recommencera depuis le début au prochain « Continuer »."
const BACK := "Retour"
const NARRATOR := "Narrateur"
const RETRY_COMBAT := "Réessayer le combat"
const RESUME_LAST_CHOICE := "Reprendre au dernier choix"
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
const CREDITS_ASSETS := "Graphismes et polices"
## Ressources graphiques et polices : une ligne par pack (voir assets/CREDITS.md).
const CREDITS_ASSETS_LINES: Array[String] = [
	"Pions et portraits : 1-Bit Doomsphere Charset, Doomland Kit et Doomhold Kit, par B77345-100 (OpenGameArt), licence CC0 ; recolorés pour ce jeu.",
	"Décor du plateau, icônes des actions et des effets : 1-Bit Pack, par Kenney (www.kenney.nl), licence CC0.",
	"Décor du plateau en couleur : Tiny Town, par Kenney (www.kenney.nl), licence CC0.",
	"Pions et portraits en couleur, armes au sol et icône du jeu : Tiny Dungeon, par Kenney (www.kenney.nl), licence CC0.",
	"Police des titres : Press Start 2P, © 2012 The Press Start 2P Project Authors, SIL Open Font License 1.1 (texte ci-dessous).",
	"Police du texte : Silkscreen, © 2001 The Silkscreen Project Authors, SIL Open Font License 1.1 (texte ci-dessous).",
	"Police des textes longs : Pixel Operator, par Jayvee Enaguas, licence CC0.",
]
## Licence de chaque police, livrée avec le jeu : titre de la section, puis fichier.
const CREDITS_FONT_LICENSES: Array[Array] = [
	["Press Start 2P — SIL Open Font License 1.1", "res://assets/fonts/PressStart2P-OFL.txt"],
	["Silkscreen — SIL Open Font License 1.1", "res://assets/fonts/Silkscreen-OFL.txt"],
]
const CREDITS_TOOLS := "Outils"
const CREDITS_TOOLS_BODY := "Tests automatisés avec gdUnit4 (licence MIT), non inclus dans le jeu exporté."
const CREDITS_THIRD_PARTY := "Composants tiers de Godot Engine"
const CREDITS_LICENSES := "Textes des licences"
## Mention d'attribution officielle, recopiée mot pour mot depuis le SRD
## 5.2.1. Ne pas la traduire ni la reformuler (exigence de la licence).
const SRD_ATTRIBUTION := "This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode."
const LARGE_TEXT := "Texte agrandi"
const PALETTE := "Palette"
## Noms des palettes de l'écran (Palette.SCREENS), dans le même ordre.
const PALETTE_NAMES: Dictionary[StringName, String] = {
	&"color": "Couleur",
	&"cream": "Crème sur noir",
	&"amber": "Ambre",
	&"phosphor": "Vert phosphore",
	&"sepia": "Sépia",
	&"paper": "Papier",
}
const PALETTE_TOOLTIP := "Couleur, ou l'écran en deux tons, avec des dessins en noir et blanc. Papier : de l'encre sombre sur un fond clair."
## Avis de F9 : le paquet de bug est enregistré, dans ce dossier (BugReport).
const BUG_REPORT_SAVED := "Rapport de bug enregistré : %s"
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
const COMBAT_CHOICES := "Choix pendant les jets"
## Bouton du tiroir du journal, en combat.
const LOG_BUTTON := "Journal (J)"
const CHOICE_ASK := "Me demander"
const CHOICE_AUTOMATIC := "Décider pour moi"
const COMBAT_CHOICES_TOOLTIP := "Les petites décisions au milieu d'un jet, en combat comme dans le récit, pour tous les personnages. Décider pour moi : relancer un 1, garder le meilleur jet de dégâts, frapper l'ennemi qui s'éloigne, relancer un échec grâce à l'Inspiration, lancer Bouclier s'il fait rater l'attaque, ajouter l'Esprit tactique à un test raté."
## Textes flottants au-dessus des pions.
const FLOAT_MISS := "Raté !"
## Sauvegarde réussie contre une zone d'effet : la moitié des dégâts.
const FLOAT_SAVED := "Réussi !"
const FLOAT_SHIELD := "Bouclier !"
## Bulle sur chaque cible d'un sort à effet (EffectSpells).
const FLOAT_EFFECT_SPELLS: Dictionary[StringName, String] = {
	Effect.BLESSED: "Béni !",
	Effect.SHIELD_OF_FAITH: "+2 CA",
}
const FLOAT_CRITICAL := "Critique !"
const FLOAT_SURGE := "Fougue !"
## Sort prudent : au-dessus d'un allié épargné.
const FLOAT_SPARED := "Épargné"
## Visée d'un sort de zone en Sort prudent : un allié épargné.
const AREA_SPARED := "%s : épargné (Sort prudent)"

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
	Action.NOT_DYING: "Seulement sur une créature mourante (à 0 PV, pas encore stabilisée).",
	Action.CAST_AS_REACTION: "Se lance par la réaction, quand une attaque vous touche : le jeu vous le propose alors.",
	Action.SPELL_SLOT_ALREADY_USED: "Un seul emplacement de sort par tour : vous en avez déjà dépensé un.",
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
	Action.CHARMED_BY_TARGET: "Charmé par lui : vous ne pouvez ni l'attaquer, ni le viser d'un sort.",
	Action.TARGET_WRONG_TYPE: "Ce sort ne peut pas viser cette créature.",
	Action.ACTION_NOT_USED: "Prenez d'abord l'action du tour : la Fougue en donne une de plus.",
	Action.SURGED_ACTION_NOT_MAGIC: "L'action de la Fougue ne peut pas être l'action Magie.",
	Action.SPELL_SLOTS_FULL: "Tous vos emplacements de sort sont là : dépensez-en un d'abord.",
	Action.SORCERY_POINTS_FULL: "Vos points de sorcellerie sont déjà au maximum.",
	Action.METAMAGIC_UNSUITED:
	"Cette métamagie ne va pas à ce sort : Sort prudent veut un sort de zone, Sort accéléré un sort d'une action.",
	Action.QUICKENED_SPELL_LIMIT: "Sort accéléré : pas d'autre sort de niveau 1 ou plus ce tour-ci, ni avant ni après.",
	Action.NOT_PROFICIENT: "On n'aide qu'avec une compétence que l'on maîtrise.",
}

## Noms des actions du menu, tels que le SRD français les nomme.
const ACTION_NAMES: Dictionary[StringName, String] = {
	StandardAction.DASH: "Foncer",
	StandardAction.DISENGAGE: "Se désengager",
	StandardAction.DODGE: "Esquiver",
	SecondWindAction.ID: SECOND_WIND,
	InnateSorceryAction.ID: "Sorcellerie innée",
	ActionSurgeAction.ID: "Fougue",
	DivineSparkAction.ID: "Étincelle divine",
	TurnUndeadAction.ID: "Renvoi des morts-vivants",
	CreateSpellSlotAction.ID: "Nouvel emplacement",
	ConvertSpellSlotAction.ID: "Emplacement en point",
	SearchAction.ID: "Chercher",
	StandUpAction.ID: "Se relever",
	HideAction.ID: "Se cacher",
	HelpAction.ID: "Aider",
	StudyAction.ID: "Étudier",
	InfluenceAction.ID: "Influencer",
	MagicAction.ID: "Magie",
	PotionAction.ID: "Potion",
	CastSpellAction.ID: "Lancer un sort",
	InteractAction.ID: "Interagir",
	InteractAction.PICK_UP_ID: "Ramasser",
	EscapeGrappleAction.ID: "Se libérer",
	ReleaseGrappleAction.ID: "Lâcher prise",
	ReadyAction.ID: "Préparer",
}

## Une phrase par action, pour sa bulle : elle doit rester courte. Les
## valeurs (`%s`, `%d`) viennent des fiches : voir HudTexts.action_description.
const ACTION_DESCRIPTIONS: Dictionary[StringName, String] = {
	StandardAction.DASH: "Déplacement en plus, égal à votre vitesse, pour ce tour.",
	StandardAction.DISENGAGE: "Vos déplacements ne provoquent pas d'attaque d'opportunité ce tour-ci.",
	StandardAction.DODGE: "Jusqu'à votre prochain tour, les attaques des ennemis que vous voyez ont le désavantage.",
	SecondWindAction.ID: "Regagnez %s PV. %d utilisations ; un repos court en rend %d.",
	InnateSorceryAction.ID:
	"Pendant une minute (10 rounds) : avantage à vos attaques de sort, +1 au DD de vos sorts (%d). %d utilisations ; un repos long les rend.",
	ActionSurgeAction.ID:
	"Une action de plus ce tour-ci, sauf l'action Magie. %d utilisation ; un repos court la rend.",
	CreateSpellSlotAction.ID:
	"Source de magie : %d points de sorcellerie font un emplacement de sort de niveau 1, jusqu'à %d emplacements. Reste %s.",
	ConvertSpellSlotAction.ID:
	"Source de magie, sans action : un emplacement de sort devient 1 point de sorcellerie, jusqu'à %d points. Reste %s.",
	DivineSparkAction.ID:
	"Conduit divin, à %d ft (%s) : %s PV rendus à un allié, ou autant de dégâts radiants à un ennemi (sauvegarde de Constitution DD %d, la moitié si elle est réussie). %d utilisations ; un repos court en rend %d.",
	TurnUndeadAction.ID:
	"Conduit divin : chaque mort-vivant ennemi à %d ft (%s) fait une sauvegarde de Sagesse DD %d. Ratée, il est effrayé et neutralisé pendant une minute, et vous fuit ; des dégâts y mettent fin. %d utilisations ; un repos court en rend %d.",
	SearchAction.ID: "Perception contre la Discrétion de chaque ennemi caché : atteinte, il est trouvé.",
	StandUpAction.ID: "Coûte la moitié de votre vitesse (%s).",
	HideAction.ID: "Discrétion contre DD 15, hors de vue de tout ennemi.",
	HelpAction.ID:
	"Au contact : distraire un ennemi (avantage à un allié) ou stabiliser un mourant (Médecine DD 10). Ou aider un allié en vue : avantage à son prochain test d'une compétence que vous maîtrisez.",
	StudyAction.ID:
	"Intelligence (Arcanes) DD 10 sur un ennemi en vue : réussi, ses PV, ses attaques et ses capacités sont connus pour toute la partie.",
	MagicAction.ID:
	"%s : %s, 1 à %d charges, %d à %d fléchettes de %s qui touchent toujours, à répartir entre les créatures en vue (%s).",
	PotionAction.ID: "Boire une %s, ou la faire boire à une créature au contact : elle regagne %s PV. Reste %s.",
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
	MoveAction.ID: "Se déplacer",
	StandardAction.DASH: "Foncer",
	StandardAction.DISENGAGE: "Se désengager",
	StandardAction.DODGE: "Esquiver",
	SearchAction.ID: "Chercher",
	HideAction.ID: "Se cacher",
	HelpAction.ID: "Aider",
	StudyAction.ID: "Étudier",
	InfluenceAction.ID: "Influencer",
	MagicAction.ID: "Magie",
	CastSpellAction.ID: "Lancer un sort",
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

## Mains nues : le menu, sous les armes (Frapper, Agripper, Pousser).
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
	WeaponDef.LOADING: "Chargement",
}

## Raisons d'avantage ou de désavantage, affichées après le jet.
const ADVANTAGE_REASONS: Dictionary[StringName, String] = {
	AdvantageResolver.TARGET_DODGING: "la cible esquive",
	AdvantageResolver.ATTACKER_SAPPED: "attaquant sapé",
	AdvantageResolver.LONG_RANGE: "longue portée",
	AdvantageResolver.ENEMY_NEARBY: "ennemi au contact",
	AdvantageResolver.ATTACKER_HIDDEN: "attaquant caché",
	AdvantageResolver.TARGET_UNSEEN: "cible invisible",
	AdvantageResolver.TARGET_UNCONSCIOUS: "cible inconsciente",
	AdvantageResolver.TARGET_PARALYZED: "cible paralysée",
	AdvantageResolver.TARGET_PRONE: "cible à terre au contact",
	AdvantageResolver.TARGET_PRONE_FAR: "cible à terre, de loin",
	AdvantageResolver.ATTACKER_PRONE: "attaquant à terre",
	AdvantageResolver.TARGET_VEXED: "Vex",
	AdvantageResolver.TARGET_GUIDED: "cible éclairée (Éclair traçant)",
	AdvantageResolver.INNATE_SORCERY: "Sorcellerie innée",
	AdvantageResolver.PACK_TACTICS: "allié au contact de la cible (Pack Tactics)",
	AdvantageResolver.TARGET_DISTRACTED: "cible distraite (Aider)",
	AdvantageResolver.ATTACKER_GRAPPLED: "attaquant agrippé",
	AdvantageResolver.HEAVY_WEAPON: "arme trop lourde",
	AdvantageResolver.ATTACKER_POISONED: "attaquant empoisonné",
	AdvantageResolver.ATTACKER_FRIGHTENED: "attaquant effrayé, la source de sa peur en vue",
}

## Raisons de mort, pour le journal.
const DEATH_REASONS: Dictionary[StringName, String] = {
	CombatantDiedEvent.MONSTER_AT_ZERO: "%s tombe à 0 PV et meurt.",
	CombatantDiedEvent.MASSIVE_DAMAGE: "Dégâts massifs : %s meurt sur le coup.",
	CombatantDiedEvent.DEATH_SAVES: "Troisième échec : %s meurt.",
}

const SHOVE_PUSH := "Repousser"
const SHOVE_PRONE := "À terre"

## Nom de ce qui est testé, dans les questions : « Attaque », « Discrétion »…
const TEST_NAMES: Dictionary[StringName, String] = {
	D20Test.ATTACK: "Attaque",
	CharacterDef.STEALTH: "Discrétion",
	CharacterDef.PERCEPTION: "Perception",
	CharacterDef.MEDICINE: "Médecine",
	CharacterDef.ARCANA: "Arcanes",
	CharacterDef.INTIMIDATION: "Intimidation",
	CharacterDef.PERSUASION: "Persuasion",
	D20Test.CONSTITUTION_SAVE: "Sauvegarde de Constitution",
	D20Test.DEATH_SAVE: "Jet contre la mort",
	D20Test.INITIATIVE: "Initiative",
	D20Test.STRENGTH_SAVE: "Sauvegarde de Force",
	D20Test.DEXTERITY_SAVE: "Sauvegarde de Dextérité",
	D20Test.INTELLIGENCE_SAVE: "Sauvegarde d'Intelligence",
	D20Test.WISDOM_SAVE: "Sauvegarde de Sagesse",
	D20Test.CHARISMA_SAVE: "Sauvegarde de Charisme",
	CharacterDef.ATHLETICS: "Athlétisme",
	CharacterDef.ACROBATICS: "Acrobaties",
}

## Caractéristiques des jets de sauvegarde, et compétences pour se libérer.
const SAVE_NAMES: Dictionary[Abilities.Ability, String] = {
	Abilities.Ability.STRENGTH: "Force",
	Abilities.Ability.DEXTERITY: "Dextérité",
	Abilities.Ability.CONSTITUTION: "Constitution",
	Abilities.Ability.INTELLIGENCE: "Intelligence",
	Abilities.Ability.WISDOM: "Sagesse",
	Abilities.Ability.CHARISMA: "Charisme",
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
	CharacterDef.INVESTIGATION: "Investigation",
	CharacterDef.NATURE: "Nature",
	CharacterDef.RELIGION: "Religion",
	CharacterDef.SURVIVAL: "Survie",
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
## Page Sorts : les options de Métamagie, sous les sorts.
const SECTION_METAMAGIC := "Métamagie"
## Options de Métamagie (MetamagicFeature), et leur bulle (`%d` : le coût).
const METAMAGIC_NAMES: Dictionary[StringName, String] = {
	MetamagicFeature.CAREFUL_SPELL: "Sort prudent",
	MetamagicFeature.QUICKENED_SPELL: "Sort accéléré",
}
const METAMAGIC_DESCRIPTIONS: Dictionary[StringName, String] = {
	MetamagicFeature.CAREFUL_SPELL:
	"Pour le prochain sort de zone : vos alliés pris dans la zone (jusqu'à %d) réussissent leur sauvegarde et ne subissent rien.",
	MetamagicFeature.QUICKENED_SPELL:
	"Le prochain sort d'une action se lance par l'action bonus ; plus d'autre sort de niveau 1 ou plus ce tour-ci.",
}
## Bulle d'une option : son coût en points de sorcellerie, ce qu'il en reste.
const METAMAGIC_COST := "Coûte %s ; il vous en reste %d."
## Une option choisie attend son sort.
const METAMAGIC_ARMED_HINT := "%s : choisissez le sort (cliquez de nouveau l'option pour y renoncer)."
## Menu de commandes : ses catégories, et le retour d'une page au menu.
const MENU_ATTACK := "Attaquer"
const MENU_SPELLS := "Sorts"
## Ressource d'un lanceur de sorts (fiche, bulle d'un sort).
const SPELL_SLOTS := "Emplacements de sort"
## Bulle d'un sort mineur (SRD « Cantrips »).
const SPELL_AT_WILL := "À volonté, sans emplacement de sort."
## Le d4 de Bénédiction, dans le détail d'un jet.
const BLESSING := "Bénédiction"
const TACTICAL_MIND := "Esprit tactique"
const SHIELD_OF_FAITH_SPELL_LINE := "Une créature en vue à %s, vous compris : +%d à sa CA. Concentration, 10 minutes au plus."
const BLESS_SPELL_LINE := "Jusqu'à %s en vue à %s, vous compris : +%s à leurs jets d'attaque et de sauvegarde. Concentration, une minute au plus."
## Le sort de niveau 1 d'Initié à la magie, tant que son usage reste.
const SPELL_FREE_CAST := "%s : une fois sans emplacement (revient au repos long)."
## Bulle d'un sort sans ennemi à viser.
const SPELL_NO_TARGET := "Aucun ennemi à portée."
## Portée d'un sort de contact (Poigne électrique).
const SPELL_TOUCH := "au contact"
## Sorts de soins (HudTexts.spell_tooltip, healing_preview, magic_aim_hint).
const HEALING_TOUCH := "Une créature au contact (vous compris)"
const HEALING_IN_SIGHT := "Une créature en vue à %s ou moins (vous compris)"
const STABILIZE_SPELL_LINE := "Une créature mourante à %s ou moins devient stable : plus de jet contre la mort."
const STABILIZE_SPELL_PREVIEW := "devient stable, plus de jet contre la mort."
const HEALING_AIM_STEP := "cliquez la créature à soigner (vous compris)"
const STABILIZE_AIM_STEP := "cliquez une créature mourante"
## Bouclier (PromptTexts.shield_prompt, HudTexts.spell_tooltip).
const SHIELD_MISSES := "l'attaque manquerait."
const SHIELD_STILL_HITS := "l'attaque toucherait quand même."
const SHIELD_SPELL_LINE := "Réaction, quand une attaque vous touche : +%d à la CA jusqu'au début de votre prochain tour, contre cette attaque aussi (un 20 naturel touche quand même). Aucun dégât de Projectile magique pendant ce temps."
## Sort à sauvegarde sur une créature (HudTexts.spell_tooltip,
## save_spell_preview).
const SAVE_SPELL_LINE := "Une créature en vue à %s ou moins : sauvegarde de %s DD %d, sans abri ; ratée, %s dégâts %s, réussie, rien."
const SAVE_SPELL_PREVIEW := "Rate sa sauvegarde de %s (DD %d) à %s : %s dégâts %s."
## Jet d'attaque d'un sort, par forme (SpellDef.Attack).
const SPELL_ATTACK_NAMES: Dictionary[SpellDef.Attack, String] = {
	SpellDef.Attack.MELEE: "Attaque de sort au corps à corps",
	SpellDef.Attack.RANGED: "Attaque de sort à distance",
}
## Ce que fait la touche d'un sort, en plus des dégâts (SpellDef.effect_on_hit).
const SPELL_EFFECT_ON_HIT: Dictionary[StringName, String] = {
	Effect.SLOWED: "Touchée, la cible perd 10 ft (2 cases) de vitesse jusqu'au début de votre prochain tour.",
	Effect.SHOCKED: "Touchée, la cible ne peut plus faire d'attaque d'opportunité jusqu'au début de son prochain tour.",
	Effect.SHIELDED: "+5 à la CA et aucun dégât de Projectile magique, jusqu'au début de son prochain tour.",
	Effect.GUIDED: "Touchée, la prochaine attaque contre la cible a l'avantage, jusqu'à la fin de votre prochain tour.",
}
## Forme d'une zone d'effet (Area.Shape), dans la bulle d'un sort.
const AREA_SHAPE_NAMES: Dictionary[Area.Shape, String] = {
	Area.Shape.CONE: "Cône",
	Area.Shape.CUBE: "Cube",
	Area.Shape.SPHERE: "Sphère",
}
## Bulle d'un sort de zone : elle ne trie pas.
const AREA_ALLIES := "Touche aussi les alliés pris dans la zone."
## Visée d'un sort de zone.
const AREA_AIM_HINT := "%s : pointez une direction, cliquez pour lancer (cliquez sur vous pour annuler)."
const AREA_NOBODY := "Personne dans la zone."
## Visée d'une sphère (Sommeil) : le coin de case le plus proche du pointeur
## en est le centre.
const SPHERE_AIM_HINT := "%s : pointez le centre de la sphère (un coin de case), cliquez pour lancer (cliquez sur vous pour annuler)."
## Bulle du sort Sommeil : portée, rayon, sauvegarde et DD.
const SLEEP_SPELL_LINE := "Sphère de %d ft de rayon (%s), centrée à %s : les ennemis pris dedans font une sauvegarde de %s DD %d. Ratée, ils sont engourdis jusqu'à la fin de leur prochain tour, puis la refont : ratée encore, ils s'endorment. Des dégâts les réveillent. Concentration, une minute au plus."
## Visée de Sommeil : la chance de chaque ennemi de rater sa sauvegarde.
const SLEEP_AIM_LINE := "%s : rate sa sauvegarde à %s"
const MENU_FEATURES := "Capacités"
const MENU_ACTIONS := "Actions"
const MENU_BACK := "< %s"
## Lettre de chaque coût, dans sa case sur une ligne du menu ; la fiche les
## écrit en toutes lettres à côté (BUDGET_*).
const COST_LETTERS: Dictionary[Action.Cost, String] = {
	Action.Cost.ACTION: "A",
	Action.Cost.BONUS_ACTION: "B",
	Action.Cost.REACTION: "R",
	Action.Cost.MOVEMENT: "D",
	Action.Cost.FREE: "",
}
## Bulle du bouton Attaque.
const ATTACK_TITLE := "Attaque"
const ATTACK_SLOT_HINT := "Clic sur un ennemi : attaquer. Clic ici : changer d'arme (gratuit)."
const COST_ACTION := "Action"
const COST_BONUS := "Action bonus"
const COST_MOVEMENT := "Déplacement"
const COST_FREE := "Gratuit"
## Le coût d'une action, tel que le moteur le donne (Action.cost).
const COST_NAMES: Dictionary[Action.Cost, String] = {
	Action.Cost.ACTION: COST_ACTION,
	Action.Cost.BONUS_ACTION: COST_BONUS,
	Action.Cost.REACTION: BUDGET_REACTION,
	Action.Cost.MOVEMENT: COST_MOVEMENT,
	Action.Cost.FREE: COST_FREE,
}
const OFF_HAND_REMINDER_TOOLTIP := "Après une attaque avec une arme légère, cliquez à nouveau sur l'ennemi : attaque de la main libre, par une action bonus (sans elle avec la maîtrise Nick)."
const PREVIEW_HIDE_CELLS := "Cases violettes : hors de vue de tous les ennemis."
const PREVIEW_HIDE_HERE := "Ici, personne ne vous voit : vous pouvez vous cacher."
const PREVIEW_HELP := "Cibles possibles entourées."
const PREVIEW_NO_THREAT := "Aucun ennemi ne vous menace en ce moment."
const PREVIEW_NO_HIDDEN := "Aucun ennemi caché."

const SHEET_CLOSE := "Échap, clic ou clic droit pour fermer"
const SHEET_EFFECTS := "Effets"
const SHEET_ATTACKS := "Attaques"
const SHEET_TRAITS := "Traits"
const SHEET_RESOURCES := "Ressources"
const SHEET_SKILLS := "Compétences"
const SHEET_RESISTANCES := "Résistances"
const SHEET_VULNERABILITIES := "Vulnérabilités"
const SHEET_IMMUNITIES := "Immunités"
const SHEET_ENEMY := "ennemi"
const SHEET_ALLY := "allié"
const SHEET_SPEED := "Vitesse"
const SHEET_INITIATIVE := "Initiative"
## Bonus de sauvegarde d'une caractéristique, dans sa case : « sauv. +2 ».
const SHEET_SAVE := "sauv. %s"
## Valeur d'un monstre non étudié.
const SHEET_UNKNOWN_VALUE := "?"
## Les six caractéristiques, en abrégé (cases de la fiche).
const ABILITY_ABBREVIATIONS: Dictionary[Abilities.Ability, String] = {
	Abilities.Ability.STRENGTH: "FOR",
	Abilities.Ability.DEXTERITY: "DEX",
	Abilities.Ability.CONSTITUTION: "CON",
	Abilities.Ability.INTELLIGENCE: "INT",
	Abilities.Ability.WISDOM: "SAG",
	Abilities.Ability.CHARISMA: "CHA",
}
## Types de créatures du SRD 5.2.1 (CharacterDef.creature_type).
const CREATURE_TYPE_NAMES: Dictionary[StringName, String] = {
	&"aberration": "Aberration",
	&"beast": "Bête",
	&"celestial": "Céleste",
	&"construct": "Créature artificielle",
	&"dragon": "Dragon",
	&"elemental": "Élémentaire",
	CharacterDef.FEY: "Fée",
	&"fiend": "Fiélon",
	&"giant": "Géant",
	CharacterDef.HUMANOID: "Humanoïde",
	&"monstrosity": "Créature monstrueuse",
	&"ooze": "Vase",
	&"plant": "Plante",
	&"undead": "Mort-vivant",
}
const SIZE_NAMES: Dictionary[CharacterDef.Size, String] = {
	CharacterDef.Size.TINY: "très petite",
	CharacterDef.Size.SMALL: "petite",
	CharacterDef.Size.MEDIUM: "moyenne",
	CharacterDef.Size.LARGE: "grande",
	CharacterDef.Size.HUGE: "très grande",
	CharacterDef.Size.GARGANTUAN: "gigantesque",
}
const SHEET_DOWN := "Inconscient : vitesse 0, ne peut pas agir ; au contact, toute touche contre lui est critique."
const SHEET_KNOCKED_OUT := "Assommé : à 1 PV et inconscient, sans jet contre la mort ; il se réveille s'il regagne des PV, ou après un repos court."
const KNOCK_OUT := "Assommer"
const KNOCK_OUT_TOOLTIP := "Au corps à corps, une attaque qui ferait tomber la cible à 0 PV la laisse à 1 PV, assommée. Reste actif jusqu'à ce que vous le retiriez."
const AFTERMATH_HINT := "Plus d'ennemi debout : stabilisez le mourant (Aider au contact, Médecine DD 10)."
const TACTICAL_LEGEND := "Vue tactique : sombre = arbre (bloque passage et vue), « +2 » = palissade (abri partiel), « x2 » = broussailles (2 cases), rouge = zone de menace."
const TACTICAL_HINT := "Clic droit sur un pion : sa fiche. Alt maintenu : vue tactique."

## Influencer : les deux façons, dans le menu.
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
const DIVINE_SPARK_ARMED_HINT := "Étincelle divine : cliquez un allié à soigner ou un ennemi à frapper (clic ailleurs pour annuler)."
const POTION_ARMED_HINT := "Potion : cliquez vous-même ou une créature au contact (clic ailleurs pour annuler)."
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
	row.call(
		KeyMap.physical_label(KeyMap.PHYSICAL_ACTION_KEYS[PotionAction.ID]),
		"%s : la boire ou la faire boire" % ACTION_NAMES[PotionAction.ID]
	)
	var spell_keys: PackedStringArray = []
	for key in KeyMap.SPELL_KEYS:
		spell_keys.append(KeyMap.physical_label(key))
	row.call(", ".join(spell_keys), "les sorts de la page %s, dans l'ordre" % MENU_SPELLS)
	row.call(END_TURN_KEY, END_TURN)
	row.call("Clic ou %s" % END_TURN_KEY, "action adverse suivante, en vitesse Pas à pas (Options)")
	row.call("O / N, 1, 2…", "répondre à une question")
	row.call("J", "ouvrir ou fermer le journal du combat")
	row.call(ESCAPE_KEY, "revenir en arrière dans le menu, ou ouvrir ce menu")
	return "\n".join(lines)


static func reason(code: StringName) -> String:
	return REASONS.get(code, str(code))


static func damage_type(type: DamageType.Type) -> String:
	return DAMAGE_TYPES[type]


static func action_name(kind: StringName) -> String:
	return ACTION_NAMES[kind]


static func effect_name(id: StringName) -> String:
	var entry := EffectTexts.of(id)
	return entry.name if entry != null else str(id)


## Nom d'une capacité dans le journal : son nom court, sinon son nom.
static func feature_short_name(feature: Feature) -> String:
	return feature.short_name if not feature.short_name.is_empty() else feature.display_name


## Durée en rounds dite en minutes : « une minute », « 10 minutes ».
@warning_ignore("integer_division")
static func minutes(rounds: int) -> String:
	var count := rounds / 10
	return "une minute" if count == 1 else "%d minutes" % count


static func squares(count: int) -> String:
	return "%d case%s" % [count, "" if count <= 1 else "s"]


## Vitesse sur la fiche : « 6 cases », ou « 0 » pour qui ne peut pas bouger.
static func speed(count: int) -> String:
	return squares(count) if count > 0 else "0"


## « 55 % ».
## Crédits : la licence d'un composant tiers.
static func license_line(license: String) -> String:
	return "Licence : %s" % license


static func percent(chance: float) -> String:
	return "%d %%" % roundi(chance * 100.0)


# --- Bulle au survol du plateau ------------------------------------------------


## Avertissement de l'aide du moment (un refus) : « ▼ » devant, pour qu'il
## se lise sans le rouge, que le filtre 1-bit efface.
static func warning(text: String) -> String:
	return "▼ " + text


## « de Rollo », « d'Alaina » : la préposition, élidée devant une voyelle.
static func of(name: String) -> String:
	var elided := not name.is_empty() and "AEIOUYÀÂÉÈÊËÎÏÔÛÙaeiouyàâéèêëîïôûù".contains(name[0])
	return ("d'" if elided else "de ") + name


## Couleur en BBCode : « [color=#ffd94d]texte[/color] ».
static func colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


## PV montrés : les chiffres (« PV 7 / 10 ») si `exact`, sinon l'état
## (« Blessé »). Un mort est « mort », un personnage à 0 PV « inconscient ».
static func health_text(combatant: Combatant, exact: bool) -> String:
	if combatant.dead:
		return "mort"
	if combatant.knocked_out:
		return "assommé"
	if not exact:
		return HEALTH_STATUS_NAMES[HealthStatus.of_combatant(combatant)]
	var line := "%s %d / %d" % [HIT_POINTS, combatant.hp, combatant.definition.max_hp]
	if combatant.is_down():
		line += " · inconscient"
	return line


## Un bonus serré, pour une case de la fiche : « +2 », « -1 », « +0 ».
static func compact_signed(value: int) -> String:
	return "%+d" % value


## Sous le nom, dans la fiche : « Fée de taille petite · ennemi ».
static func kind_line(definition: CharacterDef, is_enemy: bool) -> String:
	return (
		"%s de taille %s · %s"
		% [
			CREATURE_TYPE_NAMES.get(definition.creature_type, str(definition.creature_type)),
			SIZE_NAMES[definition.size],
			SHEET_ENEMY if is_enemy else SHEET_ALLY,
		]
	)


## Titre de la bulle d'un combattant : son nom (sa CA est dans le bouclier
## du cartouche, CombatantSummary).
static func unit_title(combatant: Combatant, is_enemy: bool) -> String:
	return colored("[b]%s[/b]" % combatant.display_name, Palette.DANGER if is_enemy else Palette.ALLY)


## Corps de la bulle d'un combattant, sous son cartouche (CA, PV) : distance,
## nom des effets, jets contre la mort s'il est mourant.
static func unit_body(combatant: Combatant, effect_ids: Array[StringName], distance: int) -> String:
	var lines: PackedStringArray = []
	if distance > 0:
		lines.append("au contact" if distance == 1 else "à %s" % squares(distance))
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
static func attack_tooltip(weapon: WeaponDef, estimate: AttackEstimate, off_hand: bool, nick: bool = false) -> String:
	var lines: PackedStringArray = []
	var hint := ""
	if off_hand:
		hint = OFF_HAND_NICK_HINT if nick else OFF_HAND_HINT
	lines.append(colored(hint + weapon.display_name, Palette.MUTED))
	(
		lines
		. append(
			(
				"%s pour toucher · %s dégâts"
				% [
					colored("[font_size=24][b]%s[/b][/font_size]" % percent(estimate.hit_chance), Palette.GOLD),
					HudTexts.range_text(estimate.damage_min, estimate.damage_max),
				]
			)
		)
	)
	if estimate.critical_chance >= estimate.hit_chance and estimate.hit_chance > 0.0:
		lines.append(TOOLTIP_ALWAYS_CRITICAL)
	if estimate.graze_damage > 0:
		lines.append("Graze : %d si raté" % estimate.graze_damage)
	for feature in estimate.extra_damage:
		lines.append(colored("★ %s comprise" % feature.display_name, Palette.GOLD))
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
