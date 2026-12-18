# Consignes pour les agents

Règles de travail du projet : un jeu tactique au tour par tour sous Godot, fidèle au SRD 5.2.1. Le README décrit le jeu, `docs/architecture.md` son organisation, `docs/rules-deviations.md` les écarts aux règles.

## Lire ces règles

- Chaque règle donne sa raison : c'est elle qui dit jusqu'où l'appliquer. Une application à la lettre qui ne sert pas la raison est une erreur, pas du zèle.
- Les règles marquées **(vérifié)** sont gardées par un test ou un outil : elles ne souffrent pas d'exception, et la machine le rappelle. Les autres sont des principes, appliqués avec jugement.
- Si deux règles tirent en sens contraires, ou si une règle coûte plus qu'elle ne protège : la solution la plus simple, et le dire (dans le plan, le résumé du jalon ou la PR) plutôt que d'ajouter une exception ou de la plomberie. Dans le doute, demander.

## Méthode

- Avancer jalon par jalon. Montrer un plan court avant chaque jalon (fichiers créés, choix notables, questions ouvertes) et ne passer au suivant qu'une fois le précédent validé : le commanditaire garde la main sur le jeu et sur le rythme.
- Poser les questions plutôt que de deviner sur le gameplay : le ressenti du jeu se décide avec lui.
- Tests d'abord pour tout ce qui est dans `rules/` : une règle se vérifie sans lancer le jeu, et le test dit ce qu'on attend avant qu'on l'écrive.
- Ne pas inventer de règles : la fidélité au SRD 5.2.1 est le but du jeu, il est la source de vérité. Chaque simplification est consignée dans `docs/rules-deviations.md` avec la règle officielle en regard.
- Pas de sur-ingénierie : pas de système générique sans usage réel dans le jeu. Un système sans usage se paie en lecture et en entretien sans rien rapporter.
- Fin de jalon : résumé de ce qui est fait, de ce qui reste, et des étapes pour vérifier à la main.

## Code

- Godot 4.7.2 stable, GDScript typé partout (variables, paramètres, retours), pour que l'analyse attrape les fautes avant la partie. Avertissements en erreur dans `project.godot` : déclaration non typée, accès à une propriété ou une méthode que le type connu ne garantit pas. **(vérifié : Godot, `tests/project_settings_test.gd`)**
- Style : le guide de style GDScript officiel, pour que le code ressemble à celui de la documentation de Godot ; lignes de 120 caractères au plus. Déclarations dans l'ordre officiel : signaux, enums, constantes, variables exportées, variables publiques puis privées, `@onready`, puis méthodes. gdformat met en forme, gdlint vérifie (`scripts/lint.sh`, `--fix` pour reformater). Une exemption de lint se commente dans le fichier, avec sa raison. **(vérifié : `scripts/lint.sh`, en CI)**
- Tests paramétrés de gdUnit4 : des paramètres courts (gdUnit4 relit leur texte, et la mise en forme de gdformat sur plusieurs lignes le casse). Pour des cas longs, une constante parcourue en boucle.
- `rules/` ne contient que des classes `RefCounted`, jamais de Node, et ne cite ni les autoloads ni la présentation : les règles se testent et se rejouent sans écran. **(vérifié : `tests/architecture_test.gd`)** La présentation ne calcule jamais une règle : elle la demande au moteur, pour qu'il n'y en ait qu'une version.
- Les phrases que lit le joueur sont toutes dans les classes de textes de `ui/` et les `.tres` de contenu, pour les relire et les reprendre au même endroit. Les règles n'en composent jamais : elles rendent des codes et des données ; le nom et la description d'une entité de contenu sont des données de son `.tres`, la présentation les affiche et compose le reste. Les messages pour le développeur (erreurs, assertions, console de la démo et du rejeu) restent à côté du code qu'ils décrivent.
- Commenter les concepts Godot la première fois qu'ils apparaissent : le commanditaire vient de Ruby on Rails.
- Aucun addon autre que gdUnit4 sans proposition et justification préalables : chaque addon est du code tiers à suivre et à mettre à jour avec Godot.
- Ne jamais charger une Resource (`.tres`, `.res`) depuis `user://` : une Resource peut embarquer du code, et `user://` est modifiable par n'importe qui.

## Nomenclature

Le code est en anglais, avec les mots du SRD, pour qu'un même mot désigne toujours la même chose dans le code, les tests et les échanges. Glossaire dans `docs/architecture.md`. Tout le code s'y conforme depuis le jalon M8 du plan socle (`docs/plan-socle-1.8.md`).

- Un mot par notion. `combatant` : un participant au combat ; `actor` : celui qui joue une `Action` ; `token` : son pion à l'écran. `cell` : une case de la grille ; `square` : l'unité de distance (5 ft) ; `position` : des pixels, seulement dans la présentation. `target`, jamais `victim` ; `enemy`, jamais `hostile` ; `reason`, jamais `cause` ; `item` pour tout objet, `weapon` quand il faut une arme ; `definition` pour une variable qui tient un `*Def`.
- Suffixes : `*Def` pour une fiche de données de `data/defs/` ; `*Feature` pour une capacité de `rules/features/` ; `*Action`, `*Event`, `*Window` dans leurs dossiers de `rules/`.
- Booléens : un champ est un adjectif ou un participe nu, comme dans l'API de Godot (`dead`, `stable`, `hit`, `critical`, `ranged`) ; une méthode commence par `is_`, `has_`, `can_`, ou est un verbe conjugué (`knows`, `masters`, `conceals`). Une fonction qui rend un code de refus ne s'appelle pas `can_*`.
- Actions : chaque action proposée au joueur a `const ID: StringName` ; `RECORD` est la valeur écrite dans les enregistrements et ne change jamais ; une nouvelle action donne la même valeur aux deux. Chaque action dit ce qu'elle coûte (`cost`).
- Arguments : `state` d'abord, puis celui qui agit, puis le reste, `dice` en dernier.
- Sérialisation : `to_dict` / `from_dict` pour un dictionnaire, `to_json` / `from_json` pour du texte, rien d'autre.
- Événements : sujet puis participe passé (`CombatantHealedEvent`, `DeathSaveRolledEvent`) ; un jet se range en `roll: D20Roll`, `bonus`, `total()`.
- Préparer : `Ready*` pour l'action et son mécanisme, `Readied*` pour ce qui a été préparé ; `trigger` désigne la condition, la créature qui la remplit s'appelle `enemy`.
- Signaux au passé (`decision_answered`). Un gestionnaire branché par le nœud lui-même est privé (`_on_*`) ; branché par un parent, il est public (`on_*`).
- Scènes : un `Label` finit par `Label`, un `Button` par `Button` ; une variable `@onready` porte le nom de son nœud (`_event_player` pour `%EventPlayer`).
- Une valeur écrite dans un fichier (sauvegarde, enregistrement de combat, `RECORD`) ne change que par une migration versionnée, avec un fichier de référence de l'ancienne version dans `tests/fixtures/` : la partie d'un joueur et un rejeu joint à un rapport de bug doivent toujours se relire. **(vérifié : les fichiers de référence se relisent et se rejouent en test)**

## Markdown

- Un paragraphe (ou un élément de liste) par ligne : ne jamais couper la prose pour respecter une longueur de ligne. Une retouche ne redécoupe pas tout le paragraphe, et le diff ne montre que la phrase changée.

## Vérification

- Fin de jalon : jouer soi-même les vérifications « à la main » avec des scénarios jetables (`GODOT_BIN=... scripts/scenario.sh mon_scenario.gd`, dans la scène de combat ou dans le récit, exemples dans `scripts/scenarios/`), puis en rapporter les résultats, et les captures quand l'écran a changé. Le ressenti (rythme, plaisir, clarté) reste au commanditaire.
- Avant de considérer une tâche terminée : `GODOT_BIN=/chemin/vers/godot scripts/test.sh` et `scripts/lint.sh` doivent sortir avec le code 0, et `godot --headless --path . --quit-after 30` ne doit afficher ni erreur ni avertissement. **(vérifié : en CI, sur chaque PR)**
