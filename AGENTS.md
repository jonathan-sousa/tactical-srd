# Consignes pour les agents

Règles de travail du projet : un jeu tactique au tour par tour sous Godot, fidèle au SRD 5.2.1. Le README décrit le jeu, `docs/architecture.md` son organisation, `docs/rules-deviations.md` les écarts aux règles.

## Méthode

- Avancer jalon par jalon (J0 à J6). Montrer un plan court avant chaque jalon (fichiers créés, choix notables, questions ouvertes) et ne passer au suivant qu'une fois le précédent validé.
- Poser les questions plutôt que de deviner sur le gameplay.
- Tests d'abord pour tout ce qui est dans `rules/`.
- Ne pas inventer de règles : la source de vérité est le SRD 5.2.1. Chaque simplification est consignée dans `docs/rules-deviations.md` avec la règle officielle en regard.
- Pas de sur-ingénierie : pas de système générique sans usage réel dans le jeu.
- Fin de jalon : résumé de ce qui est fait, de ce qui reste, et des étapes pour vérifier à la main.

## Code

- Godot 4.7.2 stable, GDScript typé partout (variables, paramètres, retours). Avertissements en erreur dans `project.godot` : déclaration non typée, accès à une propriété ou une méthode que le type connu ne garantit pas.
- Style : le guide de style GDScript officiel, lignes de 120 caractères au plus. Déclarations dans l'ordre officiel : signaux, enums, constantes, variables exportées, variables publiques puis privées, `@onready`, puis méthodes. gdformat met en forme, gdlint vérifie (`scripts/lint.sh`, `--fix` pour reformater). Une exemption de lint se commente dans le fichier, avec sa raison.
- Tests paramétrés de gdUnit4 : des paramètres courts (gdUnit4 relit leur texte, et la mise en forme de gdformat sur plusieurs lignes le casse). Pour des cas longs, une constante parcourue en boucle.
- `rules/` ne contient que des classes `RefCounted`, jamais de Node. La présentation ne calcule jamais une règle.
- Les règles ne composent jamais de phrase : elles rendent des codes et des données. Le nom et la description d'une entité de contenu sont des données de son `.tres` ; la présentation les affiche et compose le reste. Aucune phrase hors des classes de textes de `ui/` et des `.tres` de contenu (seule exception : les deux lignes de console d'`Autoplay`, voir `docs/architecture.md`).
- Commenter les concepts Godot la première fois qu'ils apparaissent : le commanditaire vient de Ruby on Rails.
- Aucun addon autre que gdUnit4 sans proposition et justification préalables.
- Ne jamais charger une Resource (`.tres`, `.res`) depuis `user://`.

## Nomenclature

Le code est en anglais, avec les mots du SRD. Glossaire dans `docs/architecture.md`. Tout le code s'y conforme depuis le jalon M8 du plan socle (`docs/plan-socle-1.8.md`).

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
- Une valeur écrite dans un fichier (sauvegarde, enregistrement de combat, `RECORD`) ne change que par une migration versionnée, avec un fichier de référence de l'ancienne version dans `tests/fixtures/`.

## Markdown

- Un paragraphe (ou un élément de liste) par ligne : ne jamais couper la prose pour respecter une longueur de ligne.

## Vérification

- Fin de jalon : jouer soi-même les vérifications « à la main » avec des scénarios jetables (`GODOT_BIN=... scripts/scenario.sh mon_scenario.gd`, exemple dans `scripts/scenarios/`), puis en rapporter les résultats et les captures.
- Avant de considérer une tâche terminée : `GODOT_BIN=/chemin/vers/godot scripts/test.sh` et `scripts/lint.sh` doivent sortir avec le code 0, et `godot --headless --path . --quit-after 30` ne doit afficher ni erreur ni avertissement.
