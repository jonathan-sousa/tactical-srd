# Sauvegardes de référence

Fichiers écrits par une version publiée du jeu, pour vérifier que les versions suivantes les reprennent encore (`tests/autoload/save_manager_test.gd`). Comme les enregistrements de `tests/fixtures/records`, ils ne se régénèrent pas : un format qui change garde ses anciens fichiers, et on en ajoute de nouveaux à côté.

- `save-v5-1.7.3.json` : sauvegarde au format 5, écrite par la 1.7.3 en mode démo (`--autoplay --seed=42`), à l'étape de la bande : après l'embuscade, le Roublard porte la baguette (7 charges) et a tiré une flèche. Copiée telle quelle depuis `user://autoplay_save.json`, le 3 décembre 2026.

## Fichier de la 1.8.0

- `save-v6-1.8.0.json` : sauvegarde au format 6 (capacités rangées par id dans `resources`, objets gardés dans `extra_items`), écrite par la 1.8.0 en reprenant `save-v5-1.7.3.json` : même étape, même groupe. Produite le 4 décembre 2026 (plan socle 1.8, jalon M7), avec le script jetable donné dans `tests/fixtures/records/README.md`, qui écrit aussi l'enregistrement v7.
