# Journal des versions

Toutes les évolutions notables du projet sont consignées ici. Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Les écarts aux règles du SRD 5.2.1 sont détaillés dans `docs/rules-deviations.md`.

## [Non publié]

### Modifié

- Scène de combat : noms publics du contrôleur plus parlants (`try_action`, `take_command`, `after_action`, `answer_pending`). Suivi dans `docs/plan-suites-1.7.3.md`.
- Règles : `Movement` est seul à écrire le déplacement restant du tour, et reçoit `speed_in_squares`, `FEET_PER_SQUARE` et `SLOW_SQUARES` ; `AttackKind` passe à `Targeting` ; le suivi des tentatives d'Influencer passe à `InfluenceAction` ; le déclencheur d'une action préparée est un `ReadyTrigger` typé.
- Tests du dialogue et du menu pause : ils passent par des types (`DialogueBox`, `PauseMenu`) ; plus aucun test ne lit une propriété ou n'appelle une méthode par son nom.

## [1.7.3] - 2026-12-03

Version de solidité, suites de la revue de la 1.7.2 : le jeu se comporte exactement comme en 1.7.2. Suivi détaillé dans `docs/plan-1.7.3.md`.

### Modifié

- Publication : une release n'est exportée et publiée qu'une fois les tests et le lint verts, et seul le job de publication a le droit d'écrire.
- Intégration continue : Godot et ses modèles d'export sont vérifiés par leur somme SHA-512 (`.github/actions/setup-godot`) ; le démarrage du jeu échoue aussi sur un plantage muet.
- Règles : `Combatant.free_hands()` devient `hands_without_weapon()`, pour ne plus le confondre avec `Grappling.free_hands()` (qui compte aussi les créatures agrippées).
- Scène de combat : les lectures du joueur (tour, action d'un clic, gestes et cibles des boutons) sont rassemblées dans `PlayerOptions` ; les composants s'appellent par des références typées réglées dans `combat.tscn` au lieu de 31 Callables de `CombatSession`, et lisent la session directement au lieu de propriétés relais.
- Tests de la scène de combat : ils passent par `CombatController`, sa session et ses composants typés, sans lire de propriété privée par son nom ; un test vérifie qu'une scène chargée a toutes ses références.

### Ajouté

- Tests de compatibilité des enregistrements de combat : des fichiers écrits par la 1.7.1 (une entrée par sorte de choix, un combat complet) se relisent, se réécrivent à l'identique et se rejouent jusqu'au même résultat ; chaque action enregistrable a son lecteur.
- Tests : quitter la scène de combat pendant une question libère le combat ; la matrice `docs/srd-tests.md` ne cite que des tests existants ; `rules/` ne cite ni autoload ni classe de la présentation.

## [1.7.2] - 2026-12-01

Version de qualité : le jeu se comporte exactement comme en 1.7.1 (mêmes parties de démo, ligne à ligne), le code est rangé, outillé et documenté. Suivi détaillé dans `docs/plan-qualite-1.7.2.md`.

### Ajouté

- Licence MIT pour le code (`LICENSE`), politique de sécurité (`SECURITY.md`), formulaire de rapport de bug, modèle de PR, notes de release classées par label, Dependabot pour les actions GitHub.
- Ce journal des versions.
- Lint et formatage du GDScript (gdtoolkit : `scripts/lint.sh`, vérifié en CI).
- `docs/architecture.md` (organisation du code) et `docs/srd-tests.md` (chaque règle du SRD et ses tests).
- Tests : classes de règles sans test direct, actions de situation, mémoire libérée après un combat, outils de `scripts/` compilés ; 856 tests au total.

### Modifié

- Code mis en forme selon le guide de style officiel (lignes de 120 caractères, ordre des déclarations) ; accès non garantis par le type refusés à la compilation.
- Règles : `CombatState` découpé en classes de règles (`Movement`, `Stealth`, `Readying`, `Grappling`, `Effects`…), `rules/` rangé en sous-dossiers, chaque action s'écrit et se relit elle-même dans un enregistrement de combat (format inchangé).
- Scène de combat : le contrôleur découpé en six composants (`EventPlayer`, `ActionBar`, `ActionFlows`, `HoverPreview`, `DecisionPrompt`, `CombatHud`) qui partagent une `CombatSession` ; textes rangés par domaine (`LogTexts`, `HudTexts`, `PromptTexts`).
- Intégration continue : actions épinglées par SHA, droits en lecture seule, tests sur les PR, lint et absence de fuite mémoire obligatoires ; `main` protégée.

### Corrigé

- Fuites mémoire : chaque combat terminé, et un combat quitté en pleine question, restaient en mémoire (cycles de références entre l'état du combat et ses fonctions de suite).
- Le banc de scénarios ne compilait plus avec le typage strict.

## [1.7.1] - 2026-12-01

### Ajouté

- Préparer un sort : Magie devient une réponse de Préparer. Le sort part tout de suite (les charges sont dépensées) et se garde par Concentration jusqu'au début du prochain tour ; des dégâts demandent une sauvegarde de Constitution, tomber inconscient la brise.
- Vitesse des combats dans les options : Lente, Normale (par défaut, deux fois plus posée qu'avant), Rapide ou Pas à pas.

### Modifié

- Préparer regroupe les trois déplacements en une réponse « Se déplacer… ».

## [1.7.0] - 2026-12-01

### Ajouté

- Ramasser n'importe quelle arme : inventaire par combattant, maîtrise selon la catégorie de l'arme, Finesse et Lourde ; les armes gardées suivent le personnage d'un combat à l'autre.
- Aider un allié à un test de compétence maîtrisée ; compétences maîtrisées sur les fiches.
- Étudier un monstre (Arcanes DD 10) pour connaître sa fiche, ses PV exacts et ses attaques, pour toute la partie.
- Influencer un gobelin en sang ou le dernier debout, pour qu'il fuie (Intimidation) ou se rende (Persuasion).
- Action Magie et Baguette de projectiles magiques (7 charges), trouvée par le Roublard après l'embuscade.

### Modifié

- Préparer accepte aussi Étudier et Influencer.

### Retiré

- Option « PV ennemis exacts », remplacée par l'action Étudier.

### Corrigé

- Le volet Attaque montre une arme ramassée pendant le tour.
- Les mentions de l'ancienne case « Attaque létale » renvoient à l'option « Assommer ».

## [1.6.0] - 2026-11-30

### Ajouté

- Barre de commandes en bas de l'écran, avec une icône par action, option et arme ; actions en trois niveaux (courantes, de situation, dans un volet).
- Barre d'initiative avec une pastille par combattant (PV, état, jets contre la mort) et bandeau « Dernier jet ».
- Préparer en deux étapes dans la barre ; page d'aide sur les commandes.

### Corrigé

- Le son de clic ne se rebranche plus sur un bouton déplacé (erreur « already connected » à chaque combat).

## [1.5.0] - 2026-11-30

### Ajouté

- Choix du joueur réglables sur Demander, Toujours ou Jamais : Chance du Halfelin, Savage Attacker, Inspiration héroïque, arme de l'attaque d'opportunité, égalité d'initiative, dé de vie au repos court.
- Assommer plutôt que tuer, espace partagé, après-combat dans le journal.
- Objets en main et au sol : deux mains, interaction gratuite, action Utiliser, armes lancées qui restent au sol.
- Frappe à mains nues, Agripper et Pousser, jets de sauvegarde.
- Action Préparer, et les dons Skillful et Versatile de l'Humain.
- Banc de scénarios (`scripts/scenario.sh`) pour vérifier les jalons dans la vraie scène.

## [1.4.0] - 2026-11-28

### Ajouté

- Terrain difficile (broussailles) et chemins pondérés.
- Bulle au survol (ennemi, allié, décor), fiche au clic droit, vue tactique (Alt).
- Panneau d'actions rangé par coût, avec aperçu sur le plateau.
- Ramper quand on est à terre.

## [1.3.0] - 2026-11-28

### Ajouté

- Un groupe de deux personnages : le Guerrier et Tobin, Roublard halfelin (Attaque sournoise, Vex, Chance, Alert, attaque de la main libre).
- Une bande de gobelins (guerrier et sbires) et une IA de groupe.
- Abri partiel derrière un muret ou une créature.
- Action Aider : distraire un ennemi ou stabiliser un allié mourant.
- Histoire : embuscade, repos court, la bande ; sauvegarde v4.
- Règles de MJ pour trouver un ennemi caché (vue dégagée, Perception passive, heurt).

## [1.2.0] - 2026-11-25

### Ajouté

- Mode démo : parties automatiques et déterministes à partir d'une graine.
- Simulateur de combat, combats de référence et invariants vérifiés sur 300 combats.
- Enregistrement et rejeu de chaque combat.
- Publication automatique des exports Windows et Linux à chaque tag de version.

## [1.1.0] - 2026-11-24

### Ajouté

- Guerrier niveau 1 complet (Great Weapon Fighting, Second Wind, Weapon Mastery, Savage Attacker, Inspiration héroïque) et Gobelin complet (arc court, Nimble Escape, se cacher).
- Économie d'action, attaques d'opportunité, avantage et désavantage, ligne de vue ; jets contre la mort.
- Prévisions, textes flottants, journal à deux niveaux ; graphismes, police, musiques et bruitages libres.
- Intégration continue et export Windows.

## [1.0.0] - 2026-11-23

### Ajouté

- Première version jouable : écran titre, menu, intro, combat Guerrier contre Gobelin, outro, options, sauvegarde et crédits.

[Non publié]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.3...HEAD
[1.7.3]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.2...v1.7.3
[1.7.2]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.1...v1.7.2
[1.7.1]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/jonathan-sousa/tactical-srd/releases/tag/v1.2.0
