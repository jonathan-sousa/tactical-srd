# Sauvegardes de référence

Fichiers écrits par une version publiée du jeu, pour vérifier que les versions suivantes les reprennent encore (`tests/autoload/save_manager_test.gd`). Comme les enregistrements de `tests/fixtures/records`, ils ne se régénèrent pas : un format qui change garde ses anciens fichiers, et on en ajoute de nouveaux à côté.

## Fichiers des versions 1.0.0 à 1.4.0

Écrits le 6 décembre 2026 par le code de chaque version, rejoué dans une copie jetable du dépôt sous Godot 4.7.2 : une nouvelle partie, puis l'intro finie, ce qui sauvegarde au début de l'embuscade. Le script jetable passait par les autoloads de la version : `SaveManager.path` vers le fichier de sortie, `GameState.new_game()`, puis `GameState.complete_step(0)` (`Outcome.DONE`).

- `save-v1-1.0.0.json` : format 1 (le Guerrier seul, sans capacités comptées), écrit par la 1.0.0 (commit 44c2e2f, « J6 : finition et export » ; la 1.0.0 n'a pas de tag).
- `save-v2-1.2.0.json` : format 2 (Second souffle et Inspiration héroïque du Guerrier), écrit par la 1.2.0 (tag v1.2.0).
- `save-v4-1.4.0.json` : format 4 (le groupe, munitions et dés de vie), écrit par la 1.4.0 (tag v1.4.0).

Le format 3 n'a été écrit par aucune version publiée (il a vécu entre deux commits du 28 novembre 2026, avant la 1.3.0) : sa migration se teste sur un dictionnaire écrit dans le test.

## Fichiers des versions 1.7.3 et suivantes

- `save-v5-1.7.3.json` : sauvegarde au format 5, écrite par la 1.7.3 en mode démo (`--autoplay --seed=42`), à l'étape de la bande : après l'embuscade, le Roublard porte la baguette (7 charges) et a tiré une flèche. Copiée telle quelle depuis `user://autoplay_save.json`, le 3 décembre 2026.

## Fichier de la 1.8.0

- `save-v6-1.8.0.json` : sauvegarde au format 6 (capacités rangées par id dans `resources`, objets gardés dans `extra_items`), écrite par la 1.8.0 en reprenant `save-v5-1.7.3.json` : même étape, même groupe. Produite le 4 décembre 2026 (plan socle 1.8, jalon M7), avec le script jetable donné dans `tests/fixtures/records/README.md`, qui écrit aussi l'enregistrement v7.

## Fichier de la 1.10.0

- `save-v7-1.10.0.json` : sauvegarde au format 7 (la partie du récit, `StoryRun.to_dict`, remplace l'étape), écrite par la 1.10.0 (jalon L3) : nouvelle partie, embuscade gagnée (le Guerrier à 5 PV, un Second souffle dépensé), repos court avec le dé de vie du Guerrier, puis la fouille des caisses réussie par le Roublard (dés `Dice.seeded(4)`) : passage `wand_found`, baguette au Roublard, bourse vide, registre de la caravane trouvé, gobelin guerrier étudié, et l'état des dés du récit (`story_dice`). Produite le 17 décembre 2026, refaite par le jalon L4 (dés, bourse et repos long, puis aides de jeu, ajoutés au format 7, pas encore publié) par un script jetable qui jouait ces étapes sur une instance de `GameState` puis écrivait `SaveManager.snapshot`.

## Fichier de la 1.12.0

- `save-v8-1.12.0.json` : sauvegarde au format 8 (la campagne jouée, `campaign`), écrite par le jalon F1.1 avant la publication de la 1.12.0 : nouvelle partie de Freeport, Alaina remarque le jeune homme en robe (Perception DD 15, dés `Dice.seeded(4)`) : passage `stranger_seen`, drapeau du même nom, racoleur étudié, et l'état des dés du récit. Produite le 20 décembre 2026 par un script jetable qui jouait ces étapes sur une instance de `GameState` (`new_game` avec la campagne `freeport`, `learn_monster`, `choose`) puis écrivait `SaveManager.snapshot`, l'heure fixée à `2026-12-20T18:00:00Z`.
