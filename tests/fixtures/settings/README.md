# Réglages de référence

Fichiers `settings.cfg` lus par `tests/autoload/settings_test.gd`. Comme les sauvegardes de `tests/fixtures/saves`, ils ne se régénèrent pas.

- `settings-1.8.0.cfg` : réglages de la version 1 du fichier (sans numéro), écrits par la 1.8.0 (`Settings.save_settings`), toutes les options changées : volumes 0,4, 0,05 et 0, plein écran, texte agrandi, combat pas à pas, Chance toujours, Savage Attacker jamais, Inspiration jamais. Produit le 6 décembre 2026 avec un script jetable qui règle ces valeurs sur une instance de `autoload/settings.gd` puis appelle `save_settings()`.
- `settings-1.9.0.cfg` : réglages de la version 2 du fichier, écrits par la 1.9.0 (`Settings.save_settings`), toutes les options changées : volumes 0,4, 0,05 et 0, plein écran, texte agrandi, palette Ambre, combat pas à pas, choix en combat décidés pour le joueur. Produit le 15 décembre 2026 avec un script jetable qui règle ces valeurs sur une instance de `autoload/settings.gd` puis appelle `save_settings()`.
- `trapped.cfg` : réglages piégés. `ConfigFile` sait recréer un objet à partir de son texte, script compris : la valeur de `music_volume` demande un objet qui porte le script `user://test_settings_trap.gd`. Lu tel quel par `ConfigFile.load`, ce script s'exécuterait. Le jeu doit ignorer tout le fichier.
