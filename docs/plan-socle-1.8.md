# Plan socle 1.8.0 : entités de contenu, nomenclature, tests

Suites de l'audit du 3 décembre 2026, après les plans qualité 1.7.2, 1.7.3 et ses suites : le projet doit pouvoir grandir sans réécriture, rester homogène (noms, nomenclature), sans usine à gaz.

On coche chaque case au fil de l'eau, dans la PR du jalon concerné. Chaque jalon a son issue GitHub (jalon GitHub « 1.8.0 »), fermée par sa PR.

Méthode : jalon par jalon selon `AGENTS.md`, plan court et validation avant chaque jalon, une branche et une PR par jalon vers `main`, fusionnée par rebase après CI verte.

## Constat de l'audit

Versions : Godot 4.7.2 est la dernière stable (la 4.8 est en développement), gdUnit4 6.2.3 et gdtoolkit 4.5.0 sont à jour. Rien à monter.

Ce qui est solide, à ne pas toucher :

- Moteur pur et déterministe : `Action.validate` / `execute` rend des `CombatEvent`, dés à graine, rejeu exact, simulateur sans affichage. C'est le schéma recommandé pour ce genre de jeu (commande, journal d'événements, hasard injecté).
- 841 tests en 69 suites, aucun test désactivé, aucun TODO, garde-fous écrits en tests (architecture, format des enregistrements, matrice SRD, chaque événement a son affichage), fuites mémoire vérifiées en CI.
- Typage strict en erreur, lint et formatage en CI, actions GitHub épinglées, sauvegarde atomique avec migrations.
- Ajouter un monstre ou une rencontre ne demande déjà que des `.tres`.

Ce qui freine l'évolution, par ordre d'importance :

1. Contenu écrit en dur. La baguette est une `WeaponDef` de sorte `ITEM` ; Projectile magique est fait de constantes dans `rules/actions/magic_action.gd:22-28` ; les capacités sont réparties sur 8 champs de `CharacterDef` (`fighting_style`, `feats`, `traits`, `second_wind_uses`, `heroic_inspiration`, `sneak_attack_dice`, `advantage_damage_dice`, `stealth_disadvantage`) et testées une à une dans 12 fichiers de règles ; la CA est un nombre ; les icônes sont indexées par identifiant dans `ui/icons.gd:16-46` et `scenes/combat/board_view.gd:73-78` ; le groupe est une constante (`autoload/game_state.gd:21`). Mesure : ajouter le Roublard a touché 56 fichiers, une action 12, une décision 7 à 8.
2. Couches annoncées mais fausses. `docs/architecture.md` dit que `data/` ne dépend de rien : `data/defs/weapon_def.gd` et `character_def.gd` citent `Abilities`, `DamageType`, `DiceExpression`. `autoload/save_manager.gd:64,66` cite `Texts` (présentation). Le garde-fou ne vérifie que `rules/`.
3. Aiguillages par type répétés. Le type d'une décision en suspens est testé dans 4 chaînes (`combat_simulator.gd:70`, `enemy_ai.gd:105`, `combat_controller.gd:524`, `decision_prompt.gd:37`) ; chaque effet a 5 tables dans `Texts` plus une de couleurs dans `token_view.gd`.
4. Règles dans la présentation : le coût de chaque action dans `ui/texts.gd:511` (`ACTION_COSTS`), des identifiants d'action dans `ui/texts.gd:196,199`, une dizaine de petits calculs (`action_bar.gd:312,428`, `combat_hud.gd:46,115`, `player_options.gd:252`, `decision_prompt.gd:120`, `hud_texts.gd:176,197,437`, `log_texts.gd:283`).
5. Nomenclature inégale (détail dans « Nomenclature ») : identité des actions (`ID` sur 11 actions sur 31, `RECORD` partout), booléens, famille Ready / Readied / Readying, `trigger` qui désigne trois choses, `position` qui est une case dans les règles et des pixels à l'écran, six paires de verbes de sérialisation, 13 noms d'événements hors modèle.
6. Scène de combat : `CombatController._ready` fait 154 lignes et mêle le choix du combat (4 modes : rejeu, escarmouche, histoire, scène seule) au câblage ; le mode de visée est fait de 5 drapeaux exclusifs (`help_armed`, `study_armed`, `influence_armed`, `magic_charges`, `picking_ready_cell`).
7. Tests : aucun chiffre de couverture ; les suites de règles redéfinissent les mêmes aides (`_dice` 21 fois, `_run` 16, `_fight` 13, `_end_turns_until` 7) ; 23 codes de refus déclarés ne sont jamais vérifiés pour leur action ; quelques tests laissent des autoloads modifiés ; un test attend 3,3 s réelles (`combat_scene_actions_test.gd:299`).
8. Petites duplications : trois tests « nombre entier » de sémantique différente (`record_fields.gd:8`, `party_member.gd:258`, `save_manager.gd:211`), `NO_CELL` déclaré 3 fois, compétences déclarées dans `D20Test` et dans `CharacterDef`, formule d'allonge 2 fois, fraction de PV 3 fois, passage v1 fait deux fois (sauvegarde et enregistrement), enregistrement de combat écrit sans passer par un fichier temporaire.
9. Outillage : pas de `mise.toml`, donc `scripts/lint.sh` ne tourne pas sur la VM (gdlint absent) ; gdtoolkit figé à 4 endroits ; `.gitattributes` oublie les `.mp3` ; le signal `combat_finished` n'est écouté par personne ; le commentaire de `rules/actions/action.gd:135` dit que GDScript n'a pas de méthode abstraite (faux depuis Godot 4.5).

## Décisions

- Feuille de route ouverte, mais direction ferme : plus de contenu en dur, des entités qu'on ajoute et retire. Choix retenu : objets, armure, sort et capacités deviennent des entités, comportement des capacités compris.
- Armure : pièce d'équipement dès maintenant, CA calculée ; les monstres gardent la CA de leur bloc.
- Formats de sauvegarde et d'enregistrement : évolution permise, avec migration ; les fichiers de référence 1.7.1 se relisent et se rejouent toujours.
- Jeu strictement identique (parties de démo des graines 42, 7 et 1234 identiques ligne à ligne), sauf vrai bug de règle : corrigé dans un jalon à part, avec son test et une ligne au CHANGELOG.
- Renommages larges permis ; une valeur écrite dans un fichier ne change que par une migration versionnée.
- Champs booléens sans préfixe, comme l'API de Godot.
- Langue : français seulement pour l'instant, anglais peut-être plus tard. Aucune phrase hors des classes de textes et des `.tres` de contenu.
- Couverture : essai sans engagement, décision après le chiffre.
- Livraison : version 1.8.0 à la fin, avec tag et release.

## Garde-fous de conception

- Une accroche (hook) est une question pure : elle rend une valeur ou une nouvelle `PendingDecision`. Elle ne lance aucun dé, n'écrit aucun état, ne garde aucun Callable. Le moteur garde l'ordre, les dés et les écritures : `AttackEstimate` et la résolution posent la même question, et l'ordre des dés ne peut pas bouger.
- Une accroche n'est ajoutée que dans la PR d'une capacité qui en a besoin, si aucune accroche existante ne l'exprime. Un bonus passif reste un nombre sur la fiche ; une capacité qu'on active reste une `Action`.
- Pas construit, volontairement : bus d'événements, priorités, réflexion, langage de script, moteur de sorts (emplacements, zones, jets), action générique « utiliser une capacité », registre de capacités, valeurs dérivées par un constructeur de personnage, maîtrise d'armure, boucliers, armure dans l'inventaire, clés de traduction.
- Restent du vocabulaire du moteur, en constantes : propriétés d'arme, maîtrises d'arme (Graze, Sap, Slow, Vex, Nick), conditions et effets. Ce sont des listes fermées du SRD, lues partout.
- Pas de `@abstract` : gdtoolkit 4.5.0 ne le lit peut-être pas, et les accroches ont de toute façon un corps vide par défaut. Le commentaire de `action.gd:135` est seulement corrigé.

## Jalons

Vérification commune à chaque jalon : `GODOT_BIN=/usr/local/bin/godot bash scripts/test.sh`, `bash scripts/lint.sh`, `godot --headless --path . --quit-after 30` sans erreur ni avertissement, test de trace des dés (M0), trois journaux de démo comparés à ceux de M0, scénario `scripts/scenarios/exemple_assommer.gd`.

### M0 — Filets de sécurité et outillage (aucun code du jeu modifié)

Issue #32.

- [x] `mise.toml` : uv et `pipx:gdtoolkit` 4.5.0 ; un test vérifie que cette version, celle de `scripts/lint.sh` et celle de `tests.yml` concordent.
- [x] `tests/helpers/tracing_dice.gd` (note chaque dé lancé), `tests/rules/dice_trace_test.gd` et ses traces de référence (embuscade et bande, graines 42, 7, 1234), écrites depuis `main`. En plus : la bande où le Roublard vide la baguette (l'IA ne s'en sert jamais), pour les dés de Projectile magique ; `scripts/write_dice_traces.gd` les réécrit après un changement voulu.
- [x] Fichiers de référence manquants, écrits depuis `main` : `tests/fixtures/saves/save-v5-1.7.3.json` (après l'embuscade, le Roublard porte la baguette) et `tests/fixtures/records/goblin_band-42-1.7.3.json` (groupe avec baguette et charges). Le fichier 1.7.1 n'a ni arme gardée ni charge : la migration de ces tables ne serait pas testée.
- [x] Journaux de démo des trois graines, capturés depuis `main`, gardés hors dépôt pour les comparaisons (sur la VM : `~/.cache/tactical-srd/demo-1.7.3/seed-<graine>.log`, lignes `[démo]` de `godot --headless --path . -- --autoplay --seed=<graine> --speed=16`).
- [x] Essai de couverture sur une branche jetable : Nano Coverage (libre, rapport LCOV, branché sur gdUnit4), à défaut `hqf-godot-coverage`. gdUnit4-coverage est écarté (essai limité à 20 fichiers). Rapport à Jonathan : chiffre pour `rules/`, lignes non couvertes des fichiers que M2 à M7 vont remanier. Les tests manquants sur ces fichiers s'écrivent ici, avant le remaniement. Rien n'est installé dans `main` sans son accord. Fait avec `hqf-godot-coverage` (outil Python externe, qui instrumente une copie du projet : aucun addon) : la seule version compilée de Nano Coverage (0.1.1) ne produit rien en ligne de commande, la 0.4.0 qui corrige cela demande de compiler une extension C++ par système. Résultat : 82,2 % des lignes (85,3 % hors outils de `scripts/`), 96,0 % pour `rules/`. 26 tests ajoutés sur les fichiers à remanier (903 tests).
- [x] `.gitattributes` : `*.mp3 binary`. Signal `combat_finished` supprimé.

### M1 — Règles écrites et couches vraies

Issue #33.

- [x] `AGENTS.md` : section « Nomenclature » (règles ci-dessous). `docs/architecture.md` : glossaire, et couches reformulées : « `rules/` et `data/defs/` forment le domaine et se connaissent ; `data/**/*.tres` est le contenu ; `autoload/` connaît le domaine ; la présentation connaît tout. »
- [x] Règle des textes : « Les règles ne composent jamais de phrase : elles rendent des codes et des données. Le nom et la description d'une entité de contenu sont des données de son `.tres` ; la présentation les affiche et compose le reste. »
- [x] `tests/rules/architecture_test.gd` : vérifie aussi `data/` (ni Node, ni autoload, ni présentation) et `autoload/` (aucune classe de `ui/` ni de `scenes/`).
- [x] `SaveManager.status_message()` supprimé : le menu choisit la phrase d'après `status`.
- [x] Coût d'une action dans les règles : `Action.Cost { ACTION, BONUS_ACTION, MOVEMENT, FREE }` et une méthode `cost()` par action ; `Texts` ne garde que les mots. Fait avec `REACTION` en plus (attaque d'opportunité, action préparée qui se déclenche) et `cost(state)` (Utiliser pour un deuxième geste avec un objet) ; `StandUpAction.cost` devient `squares_needed`. `SECOND_WIND_ID` et `KNOCK_OUT_ID` quittent `ui/texts.gd` pour leur action.

### M2 — Décisions polymorphes

Issue #34.

- [x] `PendingDecision` reçoit `decline() -> Action`, `ai_answer(state) -> Action` (par défaut `decline()`), `choice_key() -> String`, `automatic_answer(always: bool) -> Action`. Chaque fenêtre de `rules/decisions/` les redéfinit ; un test parcourt le dossier. Seules les fenêtres où le choix change quelque chose redéfinissent `ai_answer`, `choice_key` et `automatic_answer` ; `tests/rules/decision_answers_test.gd` vérifie que chaque réponse est acceptée par sa fenêtre.
- [x] Disparaissent : les chaînes de `combat_simulator.gd:70-87`, `enemy_ai.gd:103-133`, `combat_controller.gd:524-541`. `EnemyAI._initiative_rank` passe à `CombatState`.
- [x] Reste une table type → affichage : `DecisionPrompt.ask_player`, mise en `Dictionary[Script, Callable]` comme `EventPlayer`. Les clés de réglage (`Settings.HALFLING_LUCK`, etc.) viennent des fenêtres, valeurs inchangées dans le fichier d'options.

### M3 — Objets (formats de fichiers inchangés)

Issue #35.

- [x] `data/defs/item_def.gd` : `ItemDef` (`id`, `display_name`, `short_name`, `icon`, `ground_icon`). `WeaponDef` en hérite et perd `Kind.ITEM`, `charges`, `is_weapon()`, `find()`, `DATA_FOLDER`. `ItemDef.button_name()` remplace le choix nom court ou long fait dans `HudTexts`.
- [x] `MagicItemDef` (`charges`, `max_charges_per_use`, `crumbles_on_last_charge`, `spell`) et `SpellDef` (les paramètres de Projectile magique : portée, fléchettes, fléchettes par niveau, dégâts, type). Un sort d'une autre forme apportera ses scripts dans sa propre PR. `SpellDef` porte aussi son niveau (`darts_at(niveau)`) ; une charge de plus monte le sort d'un niveau.
- [x] Dossiers : `data/weapons/` reste ; la baguette va dans `data/magic_items/` ; `data/spells/magic_missile.tres`. `DataRegistry` charge armes et objets magiques dans une seule table (`item(id)`, identifiant en double refusé) et offre `DataRegistry.default()`, qui remplace `WeaponDef.find` (5 appels : `interact_action.gd:43`, `record_fields.gd:41`, `party_member.gd:123,212,226`).
- [x] `Combatant.weapons` devient `items: Array[ItemDef]`, avec `weapons()` filtré dans le même ordre (le choix d'arme de l'IA en dépend). `held`, `HandStep`, `GroundItem`, `StoryStep.gift` sont typés `ItemDef` ; les attaques restent typées `WeaponDef`. Les tests `Kind.ITEM` deviennent `is MagicItemDef`. Les champs suivent leur type : `HandStep.item`, `GroundItem.item`, `WeaponsDroppedEvent.items` ; `Combatant.item_by_id` à côté de `weapon_by_id`. `CharacterDef.weapons` reste une liste d'armes (l'équipement de départ).
- [x] `MagicAction` lit `item.spell` et `item.max_charges_per_use` ; ses constantes disparaissent. Ordre des dés gardé : d20 de la dernière charge d'abord, puis un dé par fléchette. `MagicAction.darts_for` et `can_target` reçoivent l'objet ; un objet qui ne s'effrite pas (`crumbles_on_last_charge` faux) ne lance pas de d20.
- [x] Icônes : champ `icon` des `.tres` (une `AtlasTexture`) ; `Icons.INDEX` ne garde que les actions ; `BoardView` dessine `ground_icon` (l'arc, sans image, reste dessiné). `Icons.of_attack` donne l'icône d'une attaque, arme ou option à mains nues.
- [x] Composition du groupe dans `data/story.tres` (`StoryDef.party`) au lieu de `GameState.PARTY_IDS`.
- [x] Étape la plus risquée : `Array[WeaponDef]` vers `Array[ItemDef]` (toujours `.assign`, jamais `=`), environ 140 lignes de tests à suivre. Capture d'écran du plateau et de la barre pour les icônes : jointe à la PR.

### M4 — Armure

Issue #36.

- [x] `data/defs/armor_def.gd` : `ArmorDef` (catégorie, CA de base, désavantage en Discrétion, Force requise, `armor_class_for(dex_modifier)`), `data/armor/chain_mail.tres` et `leather_armor.tres`, champ `armor` des fiches du Guerrier et du Roublard. `ArmorDef` n'hérite pas d'`ItemDef` : l'armure ne se tient ni ne se ramasse. `CharacterDef.armor_class` reste, pour la CA du bloc d'un monstre.
- [x] `Combatant.armor_class()` : armure portée, sinon CA du bloc pour un monstre, sinon 10 + Dextérité. `CharacterDef.stealth_disadvantage` disparaît ; `Stealth.roll_hide` lit l'armure. Résultat inchangé : 16 et 14.
- [x] `docs/rules-deviations.md`, premiers vrais écarts : maîtrise d'armure, perte de vitesse sous la Force requise (un test de données vérifie qu'aucune fiche n'est concernée), enfiler et retirer, boucliers. Décision de MJ : CA du bloc pour les monstres.

### M5 — Capacités en entités (les règles lisent encore par identifiant)

Issue #37.

- [x] `rules/features/feature.gd` : `Feature extends Resource` (`id`, `display_name`, `description`, `uses`, `short_rest_regain`), scripts à paramètres (`SneakAttackFeature`, `AdvantageDamageFeature`, `SecondWindFeature`), 11 fichiers `data/features/*.tres` avec noms et descriptions repris tels quels de `ui/texts.gd`. Écarts au plan : pas de `once_per_turn` ni de `title()` (aucune règle ne lit le premier ; le second composerait une phrase dans les règles, c'est `HudTexts.feature_title` qui ajoute les dés) ; `GreatWeaponFightingFeature` et `BonusActionsFeature` attendent M6, où leurs accroches liront leurs paramètres (plancher du dé, actions permises).
- [x] `CharacterDef.features: Array[Feature]`, `feature(id)`, `has_feature(id)` ; les 7 champs de capacités et leurs constantes disparaissent (les identifiants sont des constantes de `Feature`). `weapon_masteries`, `weapon_training`, `initiative_bonus` et `skill_bonuses` restent des données de la fiche.
- [x] `Combatant.resources` (utilisations restantes par capacité) et `Combatant.turn_uses` (dernier tour d'usage) remplacent `second_wind_uses`, `heroic_inspiration`, `savage_attacker_turn`, `sneak_attack_turn`. Les dés de vie restent un champ. `PartyMember.resources` suit en mémoire, le JSON garde ses anciennes clés jusqu'à M7. `Combatant.is_lucky()` disparaît dès M5 (plafond de 20 méthodes publiques de gdlint).
- [x] Second souffle reste une `Action` qui lit sa capacité (dés de soins compris) ; l'Inspiration héroïque reste une règle générale qui lit un compteur ; `ShortRest` parcourt les capacités qui récupèrent (`ShortRestResult.regained`).
- [x] Fiche et panneau : génériques (« nom : n / max »), avec deux cas gardés pour rester identiques (« Inspiration : oui/non », état de l'Attaque sournoise). Texte des traits et des ressources des quatre fiches comparé à `main` : identique au caractère près.
- [x] Tests : `tests/data/feature_values_test.gd`, et `tests/data/fixtures_parity_test.gd` qui vérifie que les fiches de `tests/helpers/fixtures.gd` valent les `.tres` (vérifié par mutation : un dé ou un bonus changé le fait échouer).
- [x] Cycle de scripts : `Feature` ne cite pas encore `CombatState` (les accroches arrivent en M6). Import, démarrage et export (`--export-pack "Linux"`) passent ; la démo jouée depuis le paquet exporté (graine 42) est identique.

### M6 — Comportement dans les capacités (le plus risqué : un commit par accroche, trace des dés après chacun)

Issue #38.

`rules/features/features.gd` : `Features`, classe statique comme `Effects`, une fonction typée par accroche, qui parcourt `combatant.definition.features` dans l'ordre de la fiche.

- [x] `weapon_die_floor(attacker, weapon, is_ranged) -> int`, pour Great Weapon Fighting (`GreatWeaponFightingFeature.die_floor`) : remplace `AttackSequence.uses_great_weapon_fighting`, `AttackResolver.GREAT_WEAPON_FIGHTING_MINIMUM` et le booléen de `AttackResolver.roll_weapon_damage` (`AttackResult.damage_die_floor` remplace `great_weapon_fighting`).
- [x] `rolls_weapon_damage_twice(state, attacker, weapon) -> bool`, pour Savage Attacker : le moteur lance le second jet et ouvre la fenêtre, comme avant. `Features.rolling_weapon_damage_twice` rend la capacité, pour que le moteur note le tour. Le champ `Feature.once_per_turn`, que M5 avait laissé de côté, sert ici : `Features` écarte une capacité déjà servie ce tour-ci.
- [x] `extra_damage_dice(state, attacker, target, weapon, mode) -> DiceExpression`, pour l'Attaque sournoise et les dégâts du Gobelin avec l'avantage : remplace `AttackSequence.sneak_attack_applies`, `AttackResolver.roll_advantage_damage` et `roll_sneak_attack` (un seul `roll_extra_damage`), et le calcul de `AttackEstimate` (`extra_damage: Array[Feature]` remplace `sneak_attack`).
- [x] `allows_bonus_action(action_id) -> bool`, pour Nimble Escape (`BonusActionsFeature.actions`) : `StandardAction` et `HideAction` posent la question.
- [x] `conceals(state, hider, observer, cell) -> bool`, pour la Discrétion naturelle : `Stealth.sees_cell_of` la pose après la ligne de vue.
- [x] `d20_decision(state, test) -> PendingDecision`, pour la Chance du Halfelin : `CombatState.continue_test` la pose avant l'Inspiration héroïque. `Combatant.is_lucky()` avait disparu dès M5.
- [x] `initiative_decision(state, owner) -> PendingDecision`, pour Alert : `CombatState.after_initiative_ties` la pose à chacun dans l'ordre d'initiative ; `InitiativeSwapWindow.for_owner` remplace `open`.
- [x] `AttackResult.extra_damage: Dictionary[Feature, DiceRoll]` remplace `sneak_attack_roll` et `advantage_damage_roll`. Journal et prévision affichent le nom de la capacité, identiques au caractère près ; seule exception, voulue : les dés du Gobelin restent annoncés « avec l'avantage » (`LogTexts.extra_damage_label`), le nom de la capacité répétant « dégâts ». La « bulle » du plan n'existe pas : aucun texte flottant ne nomme ces dés.
- [x] Lisent encore une capacité par son identifiant, comme prévu : Second souffle (une `Action`), l'Inspiration héroïque (un compteur), le bouton Second souffle de la barre, et les invites de la Chance et de Savage Attacker (pour le nom). Cycle de scripts `CharacterDef` → `Feature` → `CombatState` : import, démarrage et export passent ; la démo de la graine 7 jouée depuis le paquet exporté est identique.

### M7 — Formats : sauvegarde v6, enregistrement v7

Issue #39.

- [x] Membre du groupe : `second_wind_uses` et `heroic_inspiration` deviennent `"resources": {"second_wind": 1, "heroic_inspiration": 1}` ; `extra_weapons` devient `extra_items` ; `ammunition` et `item_charges` restent (leurs règles de récupération diffèrent). Le champ `PartyMember.extra_weapons` suit (`extra_items`). `resources` est obligatoire ; une capacité absente de la fiche y est ignorée à la reprise (`clamp_to`).
- [x] `PartyMember.upgrade_legacy(raw)`, fonction pure appelée par `SaveManager._migrate_v5_to_v6` et par une vraie chaîne de migrations dans `CombatRecord`, qui remplace la liste blanche de `combat_record.gd:147-150`. Une valeur absente ou mal formée passe telle quelle : la validation la refuse toujours. `CombatRecord._migrate` : une étape par version (v1 → v2 : le groupe ; v6 → v7 : `upgrade_legacy` ; les versions 2 à 5 n'ont pas changé le fichier). Chaque version de 1 à 6 est testée.
- [x] Aucune clé ni valeur de `to_record`, aucune constante `RECORD` ne change : le test « chaque entrée 1.7.1 se réécrit à l'identique » reste tel quel.
- [x] Un seul test « nombre entier » (`RecordFields.is_whole_number`, avec `is_finite`). Une seule écriture atomique, partagée par la sauvegarde et l'enregistrement de combat (`SaveManager.write_text`, qui crée le dossier au besoin).
- [x] Nouveaux fichiers de référence v6 et v7 écrits par cette version, à côté des anciens. Partie reprise à la main depuis la sauvegarde de M0. `save-v6-1.8.0.json` reprend `save-v5-1.7.3.json` ; `goblin_band-42-1.8.0.json` a les mêmes choix et le même résultat que celui de la 1.7.3, et se réécrit à l'identique. Reprise dans le vrai jeu (fenêtre virtuelle) : la sauvegarde 1.7.3 posée, « Continuer » ouvre le combat de la bande, le Roublard y a sa baguette (7 charges) et 19 flèches ; le combat gagné par l'IA (graine 7), la sauvegarde suivante s'écrit en v6.

### M8 — Passe de nomenclature sur le reste

Issue #40.

Application des règles de « Nomenclature » au code que M2 à M7 n'ont pas réécrit, par lots purement mécaniques : un commit par règle, tests inchangés hors renommages.

- [x] Booléens : les champs en `is_` deviennent des adjectifs nus (`dead`, `stable`, `hit`, `critical`, `ranged`, `over`…). `UnarmedStrikeAction.is_reaction` devient `opportunity` ; `AttackResult.critical_on_hit` devient `automatic_critical` (méthode `is_automatic_critical()`) ; `weapon_available`, `usable_while_incapacitated`, `tried`, `in_flyout` prennent `is_` ou `has_` ; `MagicAction.can_target`, qui rend un code, devient `validate_target`.
- [x] Identité des actions : `const ID` sur les 18 actions qui n'en avaient pas ; `ReadyAction.ATTACK` et `MOVE` cèdent la place à `AttackAction.ID` et `MoveAction.ID`. Un test vérifie que chaque `RECORD` a son `ID`. Aucun `RECORD` ne change.
- [x] Ordre des arguments : `from_dict(state, actor, entry)`, `CombatRecord.action_from_dict(state, actor, entry)`, les fonctions de textes (`HudTexts`, `LogTexts`, `PromptTexts`), `CharacterPanel.refresh`, `EscapeGrappleAction.skill` et `CombatState.roll_saving_throw` (`dice` en dernier).
- [x] Verbes de sérialisation : `Action.to_record` / `from_record` deviennent `to_dict` / `from_dict` ; `CombatRecord.encode` disparaît (`action.to_dict()`), `decode` devient `action_from_dict` ; `PartyMember.list_to` / `list_from` deviennent `to_dict_list` / `from_dict_list`.
- [x] Événements : 15 classes renommées (sujet puis participe passé), avec leurs gestionnaires d'`EventPlayer` et leurs lignes de journal ; les jets des événements de Se cacher, Chercher, Étudier, Influencer, Stabiliser et Concentration se rangent en `roll`, `bonus`, `total()`.
- [x] Famille Ready : `Readying` devient `Ready` ; la créature qui remplit la condition s'appelle `enemy` (`ReadyWindow`, `ReadyTriggerOccurredEvent`, `ReadiedActionTakenEvent`).
- [x] Glossaire : `Combatant.position` devient `cell` (les pixels de la présentation gardent `position`) ; `victim` devient `actual_target` ; `HOSTILE_NEARBY` devient `ENEMY_NEARBY` (code de refus, jamais écrit dans un fichier) ; `cause` devient `reason`.
- [x] Constantes en double : `NO_CELL` n'est plus déclaré que dans `CombatState` ; les compétences de `D20Test` cèdent la place à celles de `CharacterDef`.
- [x] Nœuds et variables `@onready` : douze nœuds renommés (`…Label`, `…Button`), chaque variable `@onready` porte le nom de son nœud. Les trois gestionnaires que la barre d'actions branche elle-même deviennent privés (`_on_*`). Les signaux étaient déjà au passé.
- [x] Aides de `Fixtures` nommées comme les fiches : `fighter_lvl1()`, `rogue_lvl1()`, `goblin_warrior()`, `goblin_minion()`, `wand_of_magic_missiles()` valent les `.tres` du même identifiant ; les fiches réduites s'appellent `bare_fighter()` et `bare_goblin()`.
- [x] Déplacements de fichiers : `readied_plan.gd` dans `rules/combat/`, `advantage_resolver.gd` et `advantage_result.gd` (qui ne sert qu'aux attaques) dans `rules/attack/`, `party_member.gd` et `short_rest*.gd` dans `rules/party/`.
- [x] Code mort repéré en M0, que M6 n'avait pas retiré : `Targeting.is_within_reach`, `InspirationWindow.failed_roll`, le paramètre `savage_attacker` de `AttackResolver.roll_damage` et `lucky` de `Dice.roll_d20`, avec leurs deux tests (le jeu passe par `SavageAttackerWindow` et `LuckWindow`, testées ailleurs).

### M9 — Scène de combat

Issue #41.

- [x] `scenes/combat/combat_setup.gd` : `CombatSetup` (RefCounted) résout le combat à jouer selon le mode (rejeu, escarmouche, histoire, scène seule) et rend rencontre, fiches, situation du groupe, graine, réglage d'Inspiration, enregistrement ou non. Testé sans scène (`combat_setup_test`). Le contrôleur choisit le mode d'après les autoloads (`_choose_setup`) ; `_ready` ne garde que le câblage (`_start_state`, `_build_views`, `_connect_views`).
- [x] `CombatSession.mode` (`enum TargetingMode { NONE, HELP, STUDY, INFLUENCE, MAGIC, READY_CELL }`) remplace les 5 drapeaux. Le choix d'une case préparée rend ensuite le mode d'avant. Nouveaux tests de scène des modes de visée (`combat_scene_targeting_test`).
- [x] Les calculs de règle listés au point 4 du constat passent dans `rules/`, chacun avec son test : `Movement.movement_after_dash` (Foncer), `AttackAction.is_off_hand_open` et `has_off_hand_weapons` (main libre, aussi pour l'IA), `Movement.squares` (pieds en cases), `Targeting.reach_squares` (formule d'allonge, écrite deux fois), `HitPoints.fraction` (fraction de PV, écrite trois fois) ; la vitesse de la fiche lit `speed_in_squares` sans retester « à terre ». `log_texts.gd:283` ne suppose plus qu'une action bonus est Nimble Escape : `ActionTakenEvent` et `HideAttemptedEvent` portent la capacité (`bonus_action_feature`, trouvée par `Features.bonus_action_feature`), et le journal affiche son nom court (`Feature.short_name`, « Nimble Escape »), identique au caractère près. Restent dans la présentation, volontairement : l'invitation à finir le tour (`combat_hud.gd`, bouton qui pulse quand plus rien ne semble possible), une aide d'affichage et non une règle ; et la réponse refusée d'avance à un déplacement préparé sans vitesse (`decision_prompt.gd`), qui lit déjà la règle (`speed_in_squares`).
- [x] Tables par effet de `Texts` regroupées en une seule table d'entrées par effet (`EffectTexts` : nom, pastille et sa couleur, journal au début et à la fin, description) ; les couleurs de `TokenView` y passent. Un test vérifie que chaque effet du moteur a son entrée complète.
- [x] Les fonctions `*_prompt` de `LogTexts` vont dans `PromptTexts`.

### M10 — Tests

Issue #42.

- [x] `tests/helpers/rules_suite.gd` : suite de base des tests de règles (`_run`, `_dice`, `_fight`, `_end_turns_until`, `_has_event`), sur le modèle de `combat_scene_suite.gd` ; les suites en héritent. Fait : 27 suites en héritent ; `_fight` reste propre à chaque suite (12 mises en place différentes, selon ce qu'elle teste), et trois suites gardent leur variante de `_run` ou `_end_turns_until`.
- [x] Codes de refus : un test par code déclaré et jamais vérifié pour son action. `AttackAction` : `TARGET_DEAD`, `BONUS_ACTION_ALREADY_USED`. `HideAction`, `InfluenceAction`, `SearchAction` : `ACTION_ALREADY_USED`. `InteractAction` : `NOTHING_TO_HANDLE`, `NO_WEAPON`, `NOT_HELD`, `NOTHING_TO_PICK_UP`. `MagicAction` : `ACTION_ALREADY_USED`, `NO_WEAPON`, `NO_TARGET`. `StandardAction` : `BONUS_ACTION_ALREADY_USED`, `INVALID_CHOICE`. `StudyAction`, `KeepDamageRollAction`, `OrderInitiativeAction`, `SwapInitiativeAction` : `NO_TARGET`. `ReadyAction` : `NO_WEAPON` hors magie. `UnarmedStrikeAction` : `ACTION_ALREADY_USED`, `NO_TARGET`, `TARGET_DEAD`, `TARGET_NOT_VISIBLE`. Fait dans `tests/rules/refusal_codes_test.gd`. `UnarmedStrikeAction` ne pouvait jamais refuser pour `TARGET_NOT_VISIBLE` (au contact, la ligne de vue passe au pire par un coin) : contrôle retiré, et un test le documente.
- [x] État global : les tests qui modifient un autoload le rétablissent dans `after_test` (`dialogue_scene_test.gd:80-139`, `combat_scene_actions_test.gd:355`, `menu_scenes_test.gd:122`, `settings_test.gd:99-110`), et `audio_manager_test` remet `last_effect` à vide. Fait, avec `Autoplay.seed_value` et `AudioManager.last_effect` dans `combat_scene_suite.gd`, et les volumes du jeu remis après les tests d'options.
- [x] Attente réelle de 3,3 s remplacée par un délai réglable. Test de `SceneRouter`. Fait : `CombatHud.warning_seconds` ; `SceneRouter._open` isole le changement de scène, qu'un test remplace (le vrai remplacerait le lanceur de gdUnit4), et `fade_duration` se règle.
- [x] Couverture : outil gardé (décision du 4 décembre 2026) : `scripts/coverage.sh` lance hqf-godot-coverage sur la suite gdUnit4, et la CI publie le résumé, sans seuil. Fait : outil lancé par `uvx` au commit figé, rapport en artefact seulement (`coverage.yml`, hors checks obligatoires). Les tests qui parcourent les constantes d'un script ne gardent que les `StringName` (la sonde ajoute un preload à chaque script). Mesure du jalon : 88,4 % des lignes, 98,5 % pour `rules/` ; `EscapeGrappleAction.success_chance`, jamais appelée, a été retirée.

## Clôture de la 1.8.0

Issue #43.

- [x] `CHANGELOG.md` : section 1.8.0.
- [x] Version 1.8.0 dans `project.godot` et `export_presets.cfg` (`1.8.0.0`).
- [x] `docs/architecture.md` et `docs/srd-tests.md` à jour, README (arborescence, prérequis).
- [x] Partie complète jouée depuis une sauvegarde 1.7.3. Dans le vrai jeu (fenêtre virtuelle) : la sauvegarde `save-v5-1.7.3.json` posée, « Continuer » ouvre le combat de la bande (Roublard : baguette à 7 charges, 19 flèches) ; le mode démo le joue (graine 7 : victoire au round 3), lit le dialogue de victoire et revient au menu. La sauvegarde finale est en v6, histoire terminée. Avec la graine 42, la bande gagne au round 3 et l'écran de défaite s'ouvre.
- [x] PR, fusion, tag `v1.8.0`, release. Release « Projet Phénix 1.8.0 » publiée le 5 décembre 2026, avec les exports Windows et Linux.

## Nomenclature (à écrire dans `AGENTS.md` en M1, à appliquer en M8)

- Un mot par notion. `combatant` : un participant ; `actor` : celui qui joue une `Action` ; `token` : son pion à l'écran. `cell` : une case de la grille ; `square` : l'unité de distance ; `position` : des pixels seulement (`Combatant.position` devient `cell`). `target`, jamais `victim` ; `enemy`, jamais `hostile` ; `reason`, jamais `cause` ; `item` pour tout `ItemDef`, `weapon` quand il faut une arme ; `definition` pour une variable qui tient un `*Def`.
- Suffixes : `*Def` pour une fiche de données de `data/defs/` ; `*Feature` pour une capacité de `rules/features/` ; `*Action`, `*Event`, `*Window` dans leurs dossiers.
- Booléens : un champ est un adjectif ou un participe nu (`dead`, `stable`, `over`, `hit`, `critical`, `ranged`, `monster`) ; une méthode commence par `is_`, `has_`, `can_`, ou est un verbe conjugué (`knows`, `masters`, `conceals`). À corriger : les 12 champs en `is_`, et `weapon_available`, `usable_while_incapacitated`, `critical_on_hit`, `tried`, `in_flyout`. `MagicAction.can_target` rend un code : il change de nom.
- Actions : chaque action proposée au joueur a `const ID: StringName` ; `RECORD` est la valeur écrite dans les fichiers et ne change jamais ; une nouvelle action donne la même valeur aux deux.
- Arguments : `state` d'abord, puis celui qui agit, puis le reste, `dice` en dernier. À corriger : les 31 `from_record(entry, actor, state)`, `CombatRecord.decode`, 7 fonctions de textes.
- Sérialisation : `to_dict` / `from_dict` pour un dictionnaire, `to_json` / `from_json` pour du texte, rien d'autre.
- Événements : sujet puis participe passé (`CombatantHealedEvent`, `DeathSaveRolledEvent`) ; un jet se range en `roll: D20Roll`, `bonus`, `total()`. 13 classes à renommer, avec leurs gestionnaires et leurs lignes de journal.
- Préparer : `Ready*` pour l'action et son mécanisme, `Readied*` pour ce qui a été préparé ; `trigger` désigne la condition, la créature qui la remplit s'appelle `enemy`.
- Signaux au passé. Un gestionnaire branché par le nœud lui-même est privé (`_on_*`) ; branché par un parent, il est public (`on_*`).
- Scènes : un `Label` finit par `Label`, un `Button` par `Button` ; une variable `@onready` porte le nom de son nœud (`_event_player` pour `%EventPlayer`).
- Dossiers : `readied_plan.gd` va dans `rules/combat/`, `advantage_resolver.gd` dans `rules/attack/`, `party_member.gd` et `short_rest*.gd` dans un nouveau `rules/party/`.

## Fichiers critiques

`rules/attack/attack_sequence.gd`, `rules/attack/attack_resolver.gd`, `rules/attack/attack_estimate.gd`, `rules/combat/combat_state.gd`, `rules/combat/combatant.gd`, `rules/actions/magic_action.gd`, `rules/hands/*.gd`, `rules/record/party_member.gd`, `rules/record/combat_record.gd`, `autoload/save_manager.gd`, `data/defs/character_def.gd`, `data/defs/weapon_def.gd`, `data/data_registry.gd`, `scenes/combat/combat_controller.gd`, `ui/texts.gd`, `ui/hud_texts.gd`, `tests/helpers/fixtures.gd`.

À réutiliser plutôt que réinventer : `tests/helpers/fixed_dice.gd`, `recorded_games.gd` et `combat_scenarios.gd` ; `scripts/find_seeds.gd` ; le motif des classes statiques (`Effects`, `Stealth`) ; la table `Dictionary[Script, Callable]` d'`EventPlayer` ; la chaîne de migrations de `SaveManager` ; `CombatState.release()` et `tests/rules/memory_test.gd` pour les fuites.

## Risques

- Déterminisme : dés supplémentaires lancés dans l'ordre de la fiche, ordre des armes conservé par `weapons()`. Le test de trace de M0 et les suites à dés truqués attrapent tout écart.
- Fuites : une capacité est une ressource partagée et sans état, sans Callable gardé ; les fenêtres rendues par une accroche vivent dans `state.pending`, déjà lâché par `release()`. Le job « aucune fuite » de la CI doit rester vert avec `DataRegistry.default()`.
- `.tres` écrits à la main, sans uid : chaque fichier déplacé demande de corriger les chemins `ext_resource` ; chaque nouveau `.gd` a son `.gd.uid` à valider après import.
- Sauvegardes des joueurs : tout fichier de référence existant doit se charger.

## Sources

- [Godot 4.7.2, version de maintenance](https://godotengine.org/article/maintenance-release-godot-4-7-2/) et [page de la 4.7](https://godotengine.org/releases/4.7/)
- [gdUnit4](https://github.com/MikeSchulze/gdUnit4), [gdtoolkit](https://github.com/scony/godot-gdscript-toolkit/releases)
- Couverture : [Nano Coverage](https://github.com/IgorBayerl/nano-coverage-godot), [hqf-godot-coverage](https://github.com/olivierpons/hqf-godot-coverage), [gdUnit4-coverage](https://github.com/godot-gdunit-labs/gdUnit4-coverage), [discussion du forum Godot](https://forum.godotengine.org/t/code-coverage-in-godot-how/116189)
- [`@abstract` dans la référence GDScript](https://docs.godotengine.org/en/4.5/classes/class_%40gdscript.html)
- Pratiques : [bonnes pratiques officielles](https://docs.godotengine.org/en/stable/tutorials/best_practices/introduction_best_practices.html), [conseils d'architecture pour projets moyens](https://github.com/abmarnie/godot-architecture-organization-advice), [architecture modulaire, GDQuest](https://www.gdquest.com/library/modular_game_architecture/)
