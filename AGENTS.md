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
- Commenter les concepts Godot la première fois qu'ils apparaissent : le commanditaire vient de Ruby on Rails.
- Aucun addon autre que gdUnit4 sans proposition et justification préalables.
- Ne jamais charger une Resource (`.tres`, `.res`) depuis `user://`.

## Markdown

- Un paragraphe (ou un élément de liste) par ligne : ne jamais couper la prose pour respecter une longueur de ligne.

## Vérification

- Fin de jalon : jouer soi-même les vérifications « à la main » avec des scénarios jetables (`GODOT_BIN=... scripts/scenario.sh mon_scenario.gd`, exemple dans `scripts/scenarios/`), puis en rapporter les résultats et les captures.
- Avant de considérer une tâche terminée : `GODOT_BIN=/chemin/vers/godot scripts/test.sh` et `scripts/lint.sh` doivent sortir avec le code 0, et `godot --headless --path . --quit-after 30` ne doit afficher ni erreur ni avertissement.
