# Architecture

Projet Phénix est un jeu Godot 4.7 en GDScript typé. Le code est rangé en trois couches, de la plus pure à la plus proche de l'écran : le domaine (les règles de `rules/` et les types de fiches de `data/defs/`, avec le contenu en `.tres` de `data/`), les services globaux (`autoload/`) et la présentation (`scenes/`, `ui/`). Une règle ne dépend jamais de l'écran : la présentation montre ce que le moteur a décidé, elle ne calcule jamais une règle elle-même.

## Les couches

| Dossier | Contenu | Dépend de |
|---|---|---|
| `rules/` | Moteur de règles du SRD 5.2.1 : classes `RefCounted` seulement, aucun nœud ni affichage. | `data/defs/`, `data/data_registry.gd` |
| `data/defs/`, `data/data_registry.gd` | Types de fiches (`CharacterDef`, `ItemDef` et ses sous-types `WeaponDef` et `MagicItemDef`, `SpellDef`, `ArmorDef`, `EncounterDef`, et pour le récit `CampaignDef`, `PassageDef`, `ChoiceDef`, `StoryCondition`, `StoryEffect`, `HandoutDef`…) et leur chargement. Une fiche emploie le vocabulaire du moteur (`Abilities`, `DamageType`, `DiceExpression`). `DataRegistry.default()` charge le contenu une fois ; les règles s'en servent pour retrouver un objet par son id (sauvegarde, enregistrement, objet ramassé). | `rules/` |
| `data/**/*.tres` | Le contenu : personnages, capacités, armes, armures, objets magiques, sorts, rencontres, campagnes du récit (`data/campaigns/<id>/` : `campaign.tres`, le groupe et le message de défaite, puis un passage par fichier dans `passages/` et une aide de jeu par fichier dans `handouts/`), glossaire des règles (`data/glossary/`, une `GlossaryEntryDef` par mot). Un objet porte ses icônes (menu de commandes, plateau). | `data/defs/` |
| `autoload/` | Services globaux de Godot (singletons) : enchaînement des écrans, partie en cours, sauvegarde, options, son, mode démo. Ils rendent des états, jamais des phrases pour le joueur. | le domaine |
| `scenes/`, `ui/` | Écrans, scène de combat et ses composants, textes, thème, polices, filtre 1-bit de tout l'écran dans la palette choisie (`ui/screen_filter.gd`, qui recolore aussi les fenêtres) et glossaire au survol (`ui/glossary_layer.gd`), les deux autoloads de la présentation. | toutes les couches |

`rules/` et `data/defs/` forment le domaine et se connaissent : une fiche lit les mots du moteur, le moteur lit les fiches. Un test (`tests/architecture_test.gd`) vérifie qu'aucun script du domaine n'hérite de `Node` ni ne cite un autoload ou une classe de `scenes/`, `ui/` ou `autoload/`, qu'aucun script de `autoload/` ne cite une classe de `scenes/` ou de `ui/` (les chemins des écrans restent permis à `SceneRouter`), que `rules/dice/` ne cite rien hors de son dossier, et que le jeu ne quitte qu'à un seul endroit (`SceneRouter.quit_game`).

Les textes : les règles ne composent jamais de phrase, elles rendent des codes (`Action.NO_AMMUNITION`, `Action.Cost.BONUS_ACTION`) et des données. Le nom et la description d'une entité de contenu sont des données de son `.tres` ; la présentation les affiche et compose le reste.

## Glossaire

Le code est en anglais, avec les mots du SRD ; les règles de nommage sont dans `AGENTS.md` (« Nomenclature »).

| Mot du code | Sens |
|---|---|
| `combatant` | Un participant au combat (`Combatant`), personnage ou monstre. |
| `actor` | Celui qui joue une `Action`. |
| `token` | Le pion d'un combattant à l'écran (`TokenView`). |
| `cell` | Une case de la grille (`Vector2i`). |
| `square` | L'unité de distance : une case, 5 ft. |
| `position` | Des pixels à l'écran, seulement dans la présentation. |
| `target` | La créature visée par une action. |
| `enemy`, `ally` | Un combattant de l'autre camp, du même camp. |
| `reason` | Un code qui dit pourquoi : le refus d'une action (`validate`), ou l'origine d'un événement (`CombatantDiedEvent.MASSIVE_DAMAGE`, `GrappleEndedEvent.GRAPPLER_DOWN`). |
| `cost` | Ce qu'une action prend dans le tour (`Action.Cost`). |
| `item`, `weapon` | Tout objet ; une arme quand il en faut une. |
| `feature`, `*Feature` | Une capacité d'une fiche (`Feature`) : style de combat, don, trait, capacité de classe ; ses sous-types ont des paramètres (`SneakAttackFeature`). |
| `definition`, `*Def` | Une fiche de données de `data/defs/` (`CharacterDef`) ; la variable qui la tient s'appelle `definition`. |
| `event` | Une chose qui s'est produite (`CombatEvent`), seul retour du moteur vers l'écran. |
| `decision`, `*Window` | Une question en suspens (`PendingDecision`) et les fenêtres qui en héritent. |
| `record` | L'enregistrement d'un combat (`CombatRecord`) ; `RECORD` : la valeur écrite pour une action, qui ne change jamais. |
| `ready`, `readied`, `trigger` | Préparer une action (`ReadyAction`), ce qui a été préparé (`ReadiedPlan`), la condition qui la déclenche. |

## Le moteur de règles (`rules/`)

- `combat/` : l'état d'un combat (`CombatState` : grille, combattants, ordre d'initiative, tour en cours, déroulé des tours, fin du combat) et les classes de règles qui le lisent et le modifient : `Stealth`, `Ready` (et ce qui a été préparé, `ReadiedPlan`), `Grappling`, `Effects`, `Knowledge`, `Concentration`, `HitPoints`, `DamageDefenses` (résistance, vulnérabilité, immunité aux types de dégâts, appliquées par `HitPoints` avant tout le reste), `Conditions` (Empoisonné, Charmé, Effrayé : ce qu'elles changent, et la condition qu'une arme inflige sur une touche), `Initiative` (tirage, égalités, capacités d'initiative), `D20Tests` (déroulé d'un test d20 : le jet, la Chance du Halfelin et l'Inspiration héroïque qui peuvent le suspendre, puis sa suite) et `SavingThrows` (jets de sauvegarde des six caractéristiques ; la Concentration y passe aussi). Un test d20 en cours est un `D20Test` : sa suite (`finish`) le reçoit une fois le dé définitif et lit sa réussite par `is_success()`. Ces classes, comme `Movement`, `Targeting`, `Cover`, `OpportunityAttacks` et `GroundItems` dans les dossiers voisins, sont statiques et reçoivent l'état en paramètre (`Stealth.is_hidden(state, combattant)`). La fin du combat (`check_end`) suit la rencontre : ses ennemis frappent pour tuer ou pour assommer (`EncounterDef.lethal`, recopié dans `Combatant.lethal`), et fuient quand assez d'entre eux sont hors de combat (`EncounterDef.flee_threshold`, événement `EnemiesFledEvent`). `CombatState.has_ally_next_to` dit si un allié debout est au contact d'une cible (Attaque sournoise, Pack Tactics).
- `actions/` : une classe par action du joueur ou de l'IA (`AttackAction`, `MoveAction`, `ReadyAction`…). Chaque action se joue en deux temps : `validate(state)` rend un code de refus (vide si l'action est possible), `execute(state, dice)` l'applique et renvoie la liste des événements produits. Chaque action enregistrable sait aussi s'écrire et se relire (`to_dict`, `from_dict`).
- `events/` : un `CombatEvent` par chose qui s'est produite (jet d'attaque, dégâts, déplacement, condition…). C'est tout ce que la présentation reçoit du moteur.
- Préparer : `ReadyAction.available_responses` dit ce qu'un combattant peut préparer ; au déclencheur, `ReadiedPlan` construit les actions qui jouent sa réponse (`responses`, `move_to`, `release_magic`, `release_spell`) et vérifie celle qui est jouée (`accepts`), et `ReadyWindow.answers` garde celles que les règles acceptent. La scène ne fait que poser les questions.
- `decisions/` : les choix en suspens. Quand une règle demande l'avis d'un joueur (attaque d'opportunité, Chance du Halfelin, Inspiration héroïque, action préparée qui se déclenche…), le moteur pose une `PendingDecision` dans `state.pending` et attend l'action qui y répond. Le dossier ne contient que des fenêtres de décision.
- `attack/` : résolution et prévision des attaques (`AttackResolver`, `AttackEstimate`, `AttackSequence`), cibles, portées et nature d'une attaque (`Targeting`, `Targeting.AttackKind`), abris (`Cover`), attaques d'opportunité (`OpportunityAttacks`), avantage et désavantage d'une attaque (`AdvantageResolver`, `AdvantageResult`), dés et modificateur des dégâts d'une arme (`WeaponDamage` : Polyvalente à deux mains, main libre sans modificateur sauf Two-Weapon Fighting), que la résolution, la prévision et la fiche demandent tous trois.
- `features/` : les capacités. `Feature` est une `Resource` de contenu (nom, description, utilisations) ; leurs fichiers sont dans `data/features/` et une fiche les liste (`CharacterDef.features`) dans l'ordre de son affichage. Une capacité qui agit a son sous-type (`SneakAttackFeature`, `HalflingLuckFeature`…), avec ses paramètres et ses accroches : des questions pures que le moteur pose par `Features` (`weapon_die_floor`, `rolls_weapon_damage_twice`, `extra_damage_dice`, `allows_bonus_action`, `conceals`, `d20_decision`, `initiative_decision`). Une accroche rend une valeur ou une nouvelle `PendingDecision` ; elle ne lance aucun dé et n'écrit rien : le moteur garde l'ordre des dés et les écritures. Ce qui change en combat est dans `Combatant` (`resources` : utilisations restantes ; `turn_uses` : tour du dernier usage d'une capacité d'une fois par tour). Une accroche ne s'ajoute qu'avec une capacité qui en a besoin.
- `magic/` : l'effet des sorts, quelle que soit leur source. `MagicMissile` vérifie une cible, lance les fléchettes et les fait frapper ; la baguette (`MagicAction`, ses charges) et l'emplacement de sort (`CastSpellAction`) s'en servent tous deux, avec le même ordre des dés. Un sort à jet d'attaque (`SpellAttacks` : la cible, l'effet d'une touche) se joue comme une attaque d'arme : `SpellDef.as_weapon` en fait une arme sans propriété ni maîtrise qui garde son sort (`WeaponDef.spell`), et `AttackSequence`, `AttackEstimate`, `AdvantageResolver` et `Cover` la traitent comme les autres ; seuls le bonus d'attaque, les dégâts (`Combatant`) et les capacités d'arme (`Features`) la distinguent. Les emplacements sont les utilisations de la capacité Incantation (`SpellcastingFeature`) : le repos long les rend comme les autres ; un sort mineur n'en dépense pas, et un seul se dépense par tour (`Combatant.turn_uses`). Les sorts et la caractéristique d'incantation sont sur la fiche (`CharacterDef.spells`, `spellcasting_ability`), puisque la capacité est partagée entre les classes. Un sort se lance par l'action ou par l'action bonus (`SpellDef.casting_time`, Mot de guérison). Un sort de soins (`HealingSpells`) vise une créature, le lanceur compris : il rend des PV (`Combatant.heal`) ou stabilise (`HitPoints.stabilize`). Magic Initiate (`MagicInitiateFeature`) lance son sort une fois sans emplacement : `Features.free_cast_feature` dit si ce lancer gratuit reste, `CastSpellAction.begin_casting` le dépense à la place de l'emplacement (sans compter pour le sort d'emplacement du tour), et l'événement du sort le porte (`free_cast`) pour le journal. Bouclier (`ShieldSpell`), seul sort de réaction, s'offre dans `AttackSequence` à la cible touchée (`ShieldWindow`) : l'attaque attend la réponse, puis reprend contre la CA relevée. La CA d'un combattant en combat se demande à `ArmorClass.of(state, combatant)`, qui ajoute les effets du moment à celle de sa fiche. Un sort à sauvegarde sur une créature (`SaveSpells`, Flamme sacrée) vise comme un sort à jet d'attaque, puis passe par `SavingThrows` ; il n'inflige rien sur une réussite. Un sort de zone (`AreaSpells`) n'a pas de cible : `CastSpellAction` porte sa direction ; les créatures prises dans `Area` font leur sauvegarde (`SavingThrows`, contre `SpellcastingFeature.save_dc`) l'une après l'autre, chaque jet passant la main au suivant par sa suite (`then`), pour qu'une décision (Chance du Halfelin) puisse s'intercaler ; les dégâts suivent, chacun attendant la sauvegarde de Concentration du précédent (`HitPoints.apply_damage_then`), puis la poussée (`Grappling.push`). Le DD se demande à `AreaSpells.save_dc(state, caster)`, qui compte la Sorcellerie innée (`InnateSorceryAction`, un effet dont la minute se compte en rounds : `Effect.Expiry.ROUND_REACHED`).
- `board/` : grille, chemins et ligne de vue (`GridPathfinder`, `LineOfSight`), cases d'une zone d'effet (`Area` : cône et cube, règle de la demi-case), déplacement sur le plateau et vitesse en cases (`Movement`). `Movement` est seul à écrire le déplacement restant du tour (`movement_left`) : un test l'impose.
- `dice/` : dés (`Dice`, `D20Roll`, expressions de dés), caractéristiques et types de dégâts. Une brique de base : rien n'y dépend de l'état d'un combat.
- `hands/` : objets en main (`Hands`, `HandsPlan`, `Inventory`), au sol (`GroundItems`) et tenus par un autre que leur propriétaire (`BorrowedItem`).
- `ai/` : l'IA des ennemis (`EnemyAI`), qui joue aussi le groupe en démo, ses règles pour les sorts (`SpellTactics` : soigner un mourant, Sorcellerie innée, zone, emplacement, sort mineur), et le simulateur de combats sans affichage (`CombatSimulator`).
- `record/` : l'enregistrement d'un combat (`CombatRecord`, champs communs aux fichiers lus dans `RecordFields`).
- `party/` : le groupe entre deux combats : ce que chaque personnage garde (`PartyMember`), le repos court (`ShortRest`, `ShortRestResult`) et le repos long, avec l'aube qui recharge les objets magiques (`LongRest`, `LongRestResult`).
- `story/` : les règles du récit, hors combat. `StoryTest` joue un test d20 d'un personnage du groupe, test de compétence ou jet de sauvegarde : le même `D20Test` qu'en combat, sans combattant, avec pour un test de compétence l'aide d'un allié (avantage) et le désavantage d'armure en Discrétion, puis la Chance du Halfelin et l'Inspiration héroïque, que le test demande lui-même (`question`, `answer`) au lieu des fenêtres du combat. Un test de parité joue les mêmes dés par les deux chemins. `StoryRun` est une partie du récit : le passage en cours (`PassageDef`, un par fichier), les drapeaux, le groupe, la bourse, les aides de jeu trouvées et l'historique ; il dit ce qu'il attend du joueur (`status` : un choix, une réponse au test, les jets de sauvegarde d'un danger, un repos, l'issue d'un combat, ou la fin), fait tomber les dégâts d'un danger (`HazardResult` ; à 0 PV hors combat, stabilisé à 1 PV), ne propose que les choix dont les conditions sont remplies (un choix trop cher est proposé mais ne se joue pas : `can_afford`), et s'écrit et se relit (`to_dict`, `from_dict`). `StoryCheck` explore toutes les situations d'une campagne (passages, drapeaux, objets reçus, bourse, issues des tests, des dangers et des combats) et rapporte les passages manquants, les situations sans choix et celles d'où aucune fin n'est atteignable ; les tests le passent sur chaque campagne, et `GameState` sur la campagne jouée au démarrage.

Les dés passent toujours par un objet `Dice` : à graine en jeu (même graine, même combat), truqués dans les tests.

## Le flux d'une action

```text
clic du joueur ──► ActionFlows construit l'action
                     │
                     ▼
             action.validate(state)  ── refus ──► ligne d'aide (raison)
                     │ vide
                     ▼
             action.execute(state, dice) ──► Array[CombatEvent]
                     │
                     ▼
             EventPlayer rejoue chaque événement
             (journal, pions animés, textes flottants, sons)
                     │
                     ▼
             state.pending ? ──► DecisionPrompt pose la question,
                                 la réponse est une nouvelle action
```

L'IA suit le même chemin : `EnemyAI.next_action(state, combattant)` choisit une action, qui est validée et exécutée de la même façon.

## La scène de combat

`scenes/combat/combat.tscn` a pour racine le contrôleur (`combat_controller.gd`). Il prépare le combat, mène le déroulé (tours, IA, rejeu, décisions) et coordonne six nœuds enfants, chacun avec son script. Il n'affiche rien lui-même.

Le combat à jouer se résout avant de monter la scène, dans `CombatSetup` (RefCounted, testé sans scène) : selon la façon de le lancer (rejeu d'un enregistrement, escarmouche de la ligne de commande, étape de l'histoire, scène seule), il rend la rencontre, les fiches, la situation du groupe, la graine, le réglage de l'Inspiration et l'enregistrement ou non. Le contrôleur lit les autoloads pour choisir la façon (`_choose_setup`), puis ne fait que câbler.



| Composant | Rôle |
|---|---|
| `EventPlayer` | Rejoue tous les événements du moteur à l'écran (journal, pions animés, textes flottants, sons) ; signale au contrôleur ce qui change le déroulé : un tour commence, le combat finit, un monstre est étudié. |
| `ActionBar` | Remplit le menu de commandes (`CommandMenu` : pages Attaquer, Capacités, Actions ; raccourcis, bulles des lignes) et tient l'état de ses lignes (`refresh` : grisé, visible, arme choisie, case du coût dépensée). Le menu ne fait que ranger, afficher et router les touches ; `CostBox` dessine la case d'un coût, sur une ligne comme sur la fiche. |
| `ActionFlows` | Mène les actions du joueur : bouton pressé, clic sur le plateau, actions en plusieurs temps (Magie, Aider, Étudier, Influencer, Interagir, Préparer). |
| `HoverPreview` | Survols et prévisions : bulles, chemin, menaces, chances de toucher, fiche au clic droit, vue tactique. |
| `DecisionPrompt` | Questions au joueur : réactions, choix parmi plusieurs réponses, action préparée qui se déclenche. La question prend la place du menu de commandes. |
| `CombatHud` | Affichage : fiche, pions et plateau rafraîchis (`refresh`, qui appelle celui du menu), à droite du plateau l'aide du moment, sinon la narration, tiroir du journal, bouton Fin de tour. |

Les composants partagent un objet `CombatSession` que le contrôleur leur donne au lancement (`_wire_components`) : l'état du combat, le personnage commandé, l'arme et les modes choisis (et l'arme que chaque personnage du groupe retrouve quand il reprend la main), la case survolée et les vues communes. Ce qu'attend le prochain clic sur le plateau est un seul mode, `session.mode` (`TargetingMode` : rien, la créature à aider, à étudier, à influencer, les cibles de Projectile magique, ou la case d'une action préparée). La session ne contient que des données, et les fonctions qui construisent l'action de chaque ligne du menu (`action_factories`) ; contrôleur et composants y lisent et écrivent directement (`session.player`, `session.busy`).

Ce que le joueur peut faire maintenant se lit avec `PlayerOptions` : est-ce son tour, l'action d'un clic sur une case, les gestes et les cibles des lignes du menu, l'arme qui peut encore servir, les cases attaquables, le tour épuisé. Ce sont des fonctions statiques qui reçoivent la session (`PlayerOptions.interactions(session)`) et ne changent rien ; elles ne gardent aucune référence, ce qui évite un cycle entre la session et ses composants.

Quand un composant a besoin d'un autre, il le déclare comme référence typée (`@export var hud: CombatHud`, `@export var controller: CombatController`), réglée dans `combat.tscn`, et l'appelle directement : `controller.try_action(action)` pour jouer une action, `hud.set_hint(...)`, `hover_preview.clear_hover()`… Un test vérifie qu'une scène chargée a toutes ces références et toutes les vues de la session. Chaque composant règle ses propres boutons (`ActionBar.connect_views`, `DecisionPrompt.connect_views`) ; la case d'un déplacement préparé remonte des composants au contrôleur, qui la relaie à `DecisionPrompt`.

Les tests de la scène passent par les mêmes types : `CombatController`, sa `session` et ses composants, jamais une propriété privée lue par son nom.

Les textes de l'interface sont dans `ui/` : `Texts` (mots, couleurs et aides communs), `LogTexts` (journal), `HudTexts` (bulles, menu, fiche, panneau ; la bulle d'une action lit ses valeurs dans les fiches, `action_description`), `PromptTexts` (questions), `TurnTexts` (bandeau de tour et intention d'un ennemi), `RollCardTexts` (contenu de la carte de jet, `RollCardContent`, que la carte `RollCard` affiche et anime ; le détail des bonus vient des règles, `BonusPart`), `EffectTexts` (une entrée par effet : nom, journal, description, le pictogramme étant dans `Icons.effect` ; celle d'une condition est sa fiche du glossaire, `description_of`) et `DemoTexts` (lignes `[démo]` de la console : résumé du combat, verdict du rejeu). Les règles ne renvoient que des codes (`Action.NO_AMMUNITION`, le coût `Action.Cost`) ; c'est la présentation qui choisit la phrase et la couleur. Les messages pour le développeur (erreurs, assertions, console de la démo et du rejeu) restent à côté du code qu'ils décrivent : `Autoplay` écrit lui-même ses deux lignes (graine et vitesse, rejeu illisible).

Polices (`ui/fonts.gd`) : Press Start 2P pour les titres, Silkscreen (capitales) pour le texte court, Pixel Operator pour le texte long. Le thème donne Pixel Operator au texte normal de tout `RichTextLabel` et Silkscreen à son gras ; un `Label` reste en Silkscreen, sauf la variante `StoryLabel` (texte des répliques du récit). Le cartouche d'un combattant se compose de `ArmorShield` et `HitPointsBar` (`ui/`) et des pictogrammes d'effets (`Icons.effect`) : `CombatantSummary` en fait la bulle courte du survol, `CombatantSheet` la carte du clic droit ; ce qu'un monstre non étudié montre se décide par `Knowledge`.

Le glossaire au survol : `Glossary` (RefCounted, testé sans scène) entoure de `[url=<id>]…[/url]` chaque forme d'un mot du glossaire dans un texte BBCode, sans toucher aux balises qui y sont, la forme la plus longue d'abord ; les fiches viennent de `DataRegistry.default()`. Un texte lié se montre dans un `RichTextLabel` branché par `GlossaryLayer.attach` : `LinkedLabel` remplace un `Label` (fiche du personnage, aide, narration, question, carte de jet), et le journal, la fiche d'un pion et la bulle posée d'une ligne du menu se branchent eux-mêmes. Un contrôle sans texte signale son survol par `GlossaryLayer.hover` (cases de coût de `CostBox` et de `TurnBudget`, bouclier de CA `ArmorShield` de la fiche d'un pion). L'autoload `GlossaryLayer`, un CanvasLayer sous le filtre 1-bit, ouvre les bulles (`GlossaryBubble`) après un instant de survol, place chacune à côté de sa mère, et ferme celles que la souris a quittées.

## Partie, sauvegarde et rejeu

- `SceneRouter` change d'écran avec un fondu, et c'est la seule porte pour quitter le jeu (`quit_game`, avec un code de sortie) : bouton Quitter, croix de la fenêtre, fin de la démo, rejeu impossible ; elle fait lâcher les sons à `AudioManager` avant de quitter. `GameState` tient la partie du récit (`StoryRun`) : il lui fournit les dés (sauvegardés par leur état, `Dice.state`, pour qu'une partie reprise relance les mêmes), prévient la sauvegarde à chaque nouveau passage (jamais au milieu d'un test) et choisit l'écran. L'écran du récit (`scenes/story/`, `StoryScreen`) joue les répliques du passage, puis ses choix (qui tente un test, ses questions, la carte de jet), son combat ou la fin ; il ne calcule aucune règle. Les aides de jeu trouvées se lisent dans `HandoutsPanel` (`ui/`), ouvert par l'écran du récit ou par le menu pause. Le groupe garde entre deux passages ses PV, ses ressources, ses armes et les objets reçus (`PartyMember.receive`), et le groupe connaît les monstres étudiés.
- `SaveManager` écrit la partie en JSON, de façon atomique (`write_text` : un fichier `.tmp` puis un renommage), avec un numéro de version et des migrations. Seul du JSON validé champ par champ est lu depuis `user://`, jamais une ressource Godot. Un seul test « nombre entier » sert à toutes ces lectures (`RecordFields.is_whole_number`).
- Chaque combat est enregistré au fil des choix du joueur (`CombatRecord`), et écrit par le même `write_text` : la graine, la situation de départ et les choix suffisent à rejouer exactement le combat, puisque l'IA et les dés sont déterministes. `Autoplay` rejoue un enregistrement ou une partie entière (mode démo). Des enregistrements écrits par des versions publiées (`tests/fixtures/records/`) et des sauvegardes de référence (`tests/fixtures/saves/`) doivent toujours se relire et se rejouer : un changement de format garde la lecture des anciens fichiers.
- Sauvegarde et enregistrement ont chacun leur chaîne de migrations, une étape par version (`SaveManager._migrations`, `CombatRecord._migrate`). Le personnage du groupe (`PartyMember`) y est commun : `PartyMember.upgrade_legacy` met au format courant un personnage d'avant la sauvegarde v6 et l'enregistrement v7 (capacités rangées par id dans `resources`, objets gardés dans `extra_items`), et les deux chaînes l'appellent. Une migration ne valide rien : une valeur absente ou mal formée passe telle quelle, et la lecture la refuse.

## Outils et vérifications

- `scripts/test.sh` : la suite gdUnit4 (règles, données, autoloads, scènes, outils).
- `scripts/lint.sh` : formatage (gdformat) et lint (gdlint).
- `scripts/coverage.sh` : couverture des lignes par la suite gdUnit4 (hqf-godot-coverage, outil externe lancé par uv), sans seuil ; la CI la publie en artefact (`coverage.yml`).
- Tests de règles : les suites de `tests/rules/` qui se servent de ses aides héritent de `tests/helpers/rules_suite.gd` (état du combat, dés truqués, `_run`, `_end_turns_until`) ; les autres, plus courtes, construisent leur combat elles-mêmes (`Fixtures.solo_combat`, `CombatState.create_party`) ; celles de la scène de combat, de `tests/helpers/combat_scene_suite.gd`. Un test qui change un autoload le remet en place dans `after_test`. Les suites qui parcourent les fichiers du projet (garde-fous, matrice du SRD, crédits des images et des sons) passent par `tests/helpers/project_files.gd`.
- CI (`.github/workflows/tests.yml`) : tests, fuites, démarrage et lint sur chaque PR et sur `main` ; `release.yml` les relance avant d'exporter et ne publie que sur un tag. Godot est installé par `.github/actions/setup-godot`, vérifié par sa somme SHA-512.
- `scripts/scenario.sh` : scénarios joués dans la vraie scène de combat, ou dans l'écran du récit à partir d'un passage, en suivant le combat qu'il ouvre, avec captures (voir `scripts/scenarios/`, un exemple pour chacun).
- `docs/srd-tests.md` : chaque règle implémentée et les tests qui la vérifient.
- `docs/rules-deviations.md` : les écarts au SRD et les décisions de MJ.
