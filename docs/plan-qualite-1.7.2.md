# Plan qualité, version 1.7.2

Remise en ordre du projet après la 1.7.1 : structure, qualité du code, tests, lint, formatage, conventions et configuration GitHub d'un projet public. Aucun changement de gameplay : le jeu doit se comporter exactement comme en 1.7.1.

On coche chaque case au fil de l'eau, dans la PR du jalon concerné.

## Décisions

- Licence du code : MIT. Les contenus gardent leur licence : SRD 5.2.1 sous CC-BY-4.0, assets sous CC0 (voir `assets/CREDITS.md`), police sous OFL, gdUnit4 sous MIT.
- Contributions : fermées pour l'instant, peut-être ouvertes plus tard (voir « Plus tard »).
- Longueur de ligne : 120 caractères, pour gdlint comme pour gdformat (le guide officiel conseille 100 ; choix du commanditaire).
- Version : 1.7.2 à la fin des jalons, avec tag et release.
- Outils : gdtoolkit 4.5.0 (gdlint et gdformat), version figée, lancé en CI. C'est un outil Python, pas un addon Godot. Repli si une syntaxe de Godot 4.7 n'est pas lue : le formateur de GDQuest.
- Couverture de code : aucun outil n'existe pour GDScript sous Godot 4 (ni gdUnit4, ni tiers). On la remplace par une matrice « règle du SRD → tests ».
- Méthode : une branche et une PR par jalon vers `main`, fusionnée par rebase après CI verte. Plan court et validation avant chaque jalon (AGENTS.md).

## État de départ (audit du 1er décembre 2026)

- gdlint : 770 problèmes, dont 644 lignes de plus de 100 caractères, 78 déclarations hors de l'ordre officiel, 17 fonctions à plus de 6 `return`, 14 classes à plus de 20 méthodes publiques, 7 arguments inutilisés, 5 chargements en double, 3 fichiers de plus de 1 000 lignes.
- gdformat : 130 fichiers sur 224 seraient reformatés.
- Deux fichiers illisibles par gdtoolkit : un `"\n"` devenu un vrai retour à la ligne dans `ui/texts.gd` (lignes 1006 et 1034) et une chaîne sur plusieurs lignes dans `tests/autoload/settings_test.gd` (ligne 91).
- Fichiers trop gros : `scenes/combat/combat_controller.gd` (2 698 lignes, 152 fonctions), `ui/texts.gd` (1 805 lignes), `rules/combat_state.gd` (1 442 lignes, 108 méthodes), `tests/scenes/combat_scene_test.gd` (1 299 lignes).
- Fonctions trop longues : `CombatRecord.decode` (environ 160 lignes), `CombatController._ready` (environ 130), `CombatState.walk` (environ 100).
- Règles calculées dans la présentation : `_can_take`, `_shows_exact_hp` et `_situation_applies` dans `combat_controller.gd`.
- Classes de règles sans test direct : `AttackSequence`, `DiceRoll`, `HandsPlan`, `PendingDecision`, `ReadiedPlan`, `InitiativeSwappedEvent`, `ReadiedTakenEvent`.
- GitHub : pas de licence, `main` non protégée, CI lancée seulement sur les push, suppression des branches fusionnées désactivée, mises à jour de sécurité Dependabot désactivées, wiki et Projects ouverts mais vides, pas de description, profil communautaire à 14 %, notes de release réduites au titre de la PR, pas de `CHANGELOG`.
- `AGENTS.md` cite le « Brief agent », absent du dépôt.

## Q0 — GitHub, projet public

Fichiers :

- [x] `LICENSE` : MIT pour le code.
- [x] README, section « Licence et attribution » : code sous MIT, contenus sous leur licence, contributions fermées pour l'instant.
- [x] `CHANGELOG.md` au format Keep a Changelog (section « Non publié », catégories Ajouté, Modifié, Corrigé, Retiré), reconstitué depuis la 1.2.0 à partir des tags et des PR.
- [x] `SECURITY.md` court, qui renvoie au signalement privé de vulnérabilités.
- [x] `.github/ISSUE_TEMPLATE/` : formulaire YAML de rapport de bug (version, système, étapes, sauvegarde ou graine), `config.yml` sans issue vierge.
- [x] `.github/pull_request_template.md` : liste de vérification (tests, lint, démarrage sans avertissement, scénarios, écarts consignés).
- [x] `.github/release.yml` : notes de release classées par label (nouveautés, corrections, technique, documentation), et création de ces labels.
- [x] `.github/dependabot.yml` : mises à jour hebdomadaires des actions GitHub.
- [x] `.gitattributes` : `addons/** linguist-vendored`, pour sortir gdUnit4 des statistiques de langage.
- [x] Workflows : actions épinglées par SHA de commit (tag en commentaire), `permissions: contents: read` par défaut, CI lancée sur les PR, sur `main` et sur les tags.
- [x] Ce plan, `docs/plan-qualite-1.7.2.md`.

Réglages du dépôt (après la fusion de la PR Q0) :

- [x] Description et page d'accueil (dernière release).
- [x] Suppression automatique des branches fusionnées.
- [x] Fusion par rebase seulement (merge commit et squash désactivés).
- [x] Wiki et Projects désactivés.
- [x] Alertes et mises à jour de sécurité Dependabot activées.
- [x] Signalement privé de vulnérabilités activé.
- [x] Ruleset « main protégée » : PR obligatoire (sans relecture requise, fusion par rebase), check `tests` obligatoire, historique linéaire, force-push et suppression interdits. Sans contournement : aucune relecture n'étant requise, l'administrateur n'en a pas besoin, et le check s'impose à tous.

Vérification :

- [x] CI verte sur la PR #16, profil communautaire relu (71 % : code de conduite et `CONTRIBUTING` attendront l'ouverture des contributions).
- [x] La PR de Q1 est la première à passer par la ruleset : sa fusion a bien été refusée tant que la CI tournait (« the base branch policy prohibits the merge »).

## Q1 — Lint, formatage et typage strict

- [x] Corriger les deux fichiers illisibles par gdtoolkit (`ui/texts.gd`, `tests/autoload/settings_test.gd`).
- [x] `gdlintrc` à la racine : `max-line-length: 120`, autres seuils par défaut (1 000 lignes par fichier, 20 méthodes publiques), `max-returns` désactivé (les `_validate` enchaînent leurs conditions de refus). `tests/gdlintrc` pour les suites de tests, sans limite de méthodes publiques.
- [x] `gdformatrc` : longueur 120, `addons/` exclu.
- [x] `scripts/lint.sh` : gdformat `--check` puis gdlint, avec la version de gdtoolkit figée ; `--fix` reformate (et remet les fins de ligne LF sous Windows).
- [x] Reformatage complet par gdformat, dans un commit à part qui ne contient rien d'autre.
- [x] Le reformatage cassait un test paramétré (gdUnit4 relit le texte des paramètres) : les 16 sauvegardes invalides deviennent une table parcourue en boucle (828 tests au lieu de 843, mêmes cas vérifiés).
- [x] Corriger les alertes restantes : ordre des déclarations (18 fichiers, par tri stable), argument inutilisé, chargements en double, ligne trop longue. Exemptions commentées dans les fichiers : phrases de `texts.gd` (longueur de ligne), méthodes publiques de `scenario_runner.gd`, `test_parameters` de gdUnit4.
- [x] Exemptions temporaires et commentées : taille de `combat_controller.gd`, `combat_state.gd`, `ui/texts.gd` et `combat_scene_test.gd`, méthodes publiques de `CombatState` et `Combatant`, à retirer en Q2 et Q3.
- [x] Avertissements de typage : `UNSAFE_PROPERTY_ACCESS` et `UNSAFE_METHOD_ACCESS` en erreur, corrigés (environ 400 cas, surtout des tests qui typaient les autoloads en `Node`). `UNSAFE_CAST` et `UNSAFE_CALL_ARGUMENT` mesurés (environ 200 cas, surtout la lecture du JSON déjà vérifiée par `typeof()`) et laissés désactivés. `addons/` est exclu par défaut (`debug/gdscript/warnings/directory_rules`).
- [x] CI : job `lint` dans `tests.yml`.
- [x] Ruleset : `lint` ajouté aux checks obligatoires, après la fusion de la PR #17.
- [x] `AGENTS.md` et README : conventions (guide de style officiel, ordre des déclarations, 120 caractères, `scripts/lint.sh` avant de considérer une tâche terminée, tests paramétrés courts).

Vérification : `scripts/lint.sh` sort avec 0, `scripts/test.sh` aussi (828 tests), démarrage sans erreur ni avertissement ; deux parties de démo (graines 42 et 7) identiques ligne à ligne à celles de `main`.

## Q2 — Découpage des règles

- [x] `.git-blame-ignore-revs` avec le SHA du commit de reformatage, tel qu'il est sur `main` après la fusion de Q1 (`f651cb0`).
- [x] Extraire de `CombatState` ses blocs autonomes, en classes statiques qui reçoivent l'état : `Movement`, `OpportunityAttacks`, `Cover`, `Targeting`, `Stealth`, `Readying`, `Grappling`, `Effects`, `Knowledge`, `GroundItems`. `CombatState` passe de 1 495 lignes et 108 méthodes à 525 lignes et 20 méthodes publiques. Appels réécrits partout (`state.walk(...)` devient `Movement.walk(state, ...)`).
- [x] `Combatant` : les opérations sur les armes portées passent dans `Inventory` (16 méthodes publiques au lieu de 22) ; les données restent dans `Combatant`.
- [x] `CombatRecord` : chaque action enregistrable a son `RECORD`, un `to_record()` et un `from_record()` ; `CombatRecord` n'aiguille plus que par type (194 lignes au lieu de 509). Champs communs dans `RecordFields`. Format des enregistrements inchangé.
- [x] Sous-dossiers dans `rules/` : `dice`, `combat`, `attack`, `board`, `hands`, `decisions`, `ai`, `record` (plus `actions` et `events`). Aucun `preload` à corriger.
- [x] Ramener dans `rules/`, avec leurs tests, les trois règles du contrôleur : `AttackAction.weapon_available`, `Knowledge.shows_exact_hp`, `SituationalActions.applies` (9 tests de plus).
- [x] Retirer les exemptions de lint de `combat_state.gd` et `combatant.gd`.
- [x] Corrigé en route : le banc de scénarios ne compilait plus depuis le typage strict de Q1 (aucun test ne le chargeait). Les scénarios lèvent les avertissements d'accès avec `@warning_ignore_start` (le banc reste sans `class_name`), et `tests/tools_test.gd` compile désormais les outils de `scripts/`.

Vérification : 838 tests verts, lint propre, démarrage sans erreur ni avertissement, scénario d'exemple joué (9 vérifications) ; trois parties de démo (graines 42, 7 et 1234) identiques ligne à ligne à celles de `main`. Les tests existants n'ont changé que pour suivre les renommages.

## Q3 — Découpage de la présentation

- [x] Scinder `combat_controller.gd` (2 847 lignes) en nœuds enfants, chacun avec son script : `EventPlayer` (lecture des événements), `HoverPreview` (survols et prévisions), `ActionBar` (barre de commandes), `ActionFlows` (parcours des actions), `DecisionPrompt` (questions au joueur), `CombatHud` (affichage). Le contrôleur (927 lignes) garde le déroulé des tours, l'IA, le rejeu et les décisions, et coordonne ses enfants.
- [x] L'état partagé (combat, personnage commandé, arme et modes choisis, survol, vues communes) vit dans `CombatSession`, que le contrôleur donne à ses enfants. Aucun composant ne connaît ses frères : ce qu'ils se demandent passe par des services de la session (Callables branchés par le contrôleur, appelés par des méthodes de redirection typées). Les signaux du contrôleur sont relayés vers le haut ou vers le bas.
- [x] Références par nom unique (`%Nom`), vérifiées dès `_ready`.
- [x] Scinder `ui/texts.gd` (2 110 lignes) par domaine : `Texts` (mots, couleurs et aides communs, 817 lignes), `LogTexts` (journal), `HudTexts` (bulles, barre, fiche, panneau), `PromptTexts` (questions).
- [x] Scinder `tests/scenes/combat_scene_test.gd` (1 324 lignes) : une suite de base (`tests/helpers/combat_scene_suite.gd`) et quatre suites qui en héritent (déroulé, plateau, actions, groupe).
- [x] Un commit par composant extrait.
- [x] Retirer les exemptions de lint restantes : il ne reste que les exemptions permanentes et commentées (phrases des textes, commandes du banc de scénarios, `test_parameters` de gdUnit4).

Vérification : 838 tests verts, lint propre, démarrage sans erreur ni avertissement ; scénario d'exemple et 11 scénarios des jalons précédents rejoués (9 passent entièrement, 2 sont périmés et échouent à l'identique sur `main`) ; trois parties de démo (graines 42, 7 et 1234) identiques ligne à ligne à celles de `main`.

## Q4 — Tests et documentation

- [x] Tests directs pour `AttackSequence`, `ReadiedPlan`, `DiceRoll` et `HandsPlan` (`attack_sequence_test`, `readied_plan_test`, `roll_results_test`) ; `InitiativeSwappedEvent` et `ReadiedTakenEvent` vérifiés là où ils sont émis. `PendingDecision`, classe de base sans logique, est couverte par ses fenêtres.
- [x] Matrice « règle du SRD → tests » dans `docs/srd-tests.md`, groupée par partie du SRD ; chaque test cité est vérifié par script.
- [x] Détection des nœuds orphelins de gdUnit4 : active d'office (« 0 orphans » à chaque lancement).
- [x] Fuites à la fermeture de la suite de tests (18 623 objets, 50 ressources) : des cycles de références entre l'état du combat et les fonctions de suite de ses tests d20. Corrigé : les tests d'initiative sont lâchés une fois l'ordre fixé, et `CombatState.release()` lâche les questions en suspens quand la scène de combat est quittée (sans cela, un combat abandonné en pleine question restait en mémoire). Vérifié par `memory_test`, et par la CI, qui échoue désormais sur toute fuite à la fermeture des tests.
- [x] `docs/architecture.md` : couches, moteur de règles, flux d'une action, composants de la scène de combat et `CombatSession`, sauvegarde et rejeu.
- [x] `AGENTS.md` : plus de renvoi au brief (absent du dépôt).
- [x] README : liens vers l'architecture et la matrice, arborescence à jour.

Vérification : 856 tests verts, aucune fuite à la fermeture, lint propre, démarrage sans erreur ni avertissement.

## Clôture de la 1.7.2

- [x] `CHANGELOG.md` : section 1.7.2.
- [x] Version 1.7.2 dans `project.godot` et `export_presets.cfg` (`1.7.2.0`).
- [x] `scripts/test.sh` (856 tests, aucune fuite), `scripts/lint.sh`, démarrage sans avertissement, scénario d'exemple ; trois parties de démo identiques ligne à ligne à celles de la 1.7.1.
- [x] PR #21, fusion, tag `v1.7.2`, release « Projet Phénix 1.7.2 » (archives Windows et Linux) ; notes classées par label (« Technique »).
- [x] Partie complète : jouée par le commanditaire sur la 1.7 (identique à la 1.7.2 côté jeu).

## Plus tard

À l'ouverture des contributions : `CONTRIBUTING.md`, code de conduite, `CODEOWNERS` sur `.github/workflows/`, relecture obligatoire dans le ruleset, formulaire d'idée dans les issues, hooks de pré-commit (gdtoolkit les fournit).
