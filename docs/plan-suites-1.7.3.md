# Plan des suites de la 1.7.3

Les restes de la revue de la 1.7.2, après la 1.7.3 : noms publics du contrôleur de combat, tests qui lisent encore des propriétés privées, quelques rangements du moteur de règles, CI plus rapide. Aucun changement de gameplay.

On coche chaque case au fil de l'eau, dans la PR du jalon concerné.

## Décisions

- Pas de numéro de version : les changements restent dans la section « Non publié » du CHANGELOG et partiront avec la prochaine version de gameplay. (Un quatrième nombre, 1.7.3.1, sortirait du versionnage sémantique et du numéro de l'exécutable Windows.)
- Noms publics du contrôleur, choisis par le commanditaire : `try_action`, `take_command`, `after_action`, `answer_pending`.
- Méthode : une branche et une PR par jalon vers `main`, fusionnée par rebase après CI verte.
- Jeu inchangé vérifié comme pour la 1.7.3 : tests, scénario d'exemple, trois parties de démo (graines 42, 7 et 1234) identiques ligne à ligne.

## R1 — Noms publics du contrôleur

- [x] `perform` devient `try_action`, `command` devient `take_command`, `continue_combat` devient `after_action`, `resolve_decisions` devient `answer_pending` (composants, tests, banc de scénarios, doc).

## R2 — Tests sans accès par nom

- [x] `dialogue_scene_test` (17 accès) et `menu_scenes_test` (12) passent par des types (`class_name DialogueBox` et `PauseMenu`, bouton et page « Commandes » en lecture seule), comme les tests de la scène de combat.

## R3 — Rangements du moteur de règles

- [ ] Le mouvement restant du tour (`movement_left`, modifié en 7 endroits) a un seul propriétaire.
- [ ] `speed_in_squares` et les constantes `FEET_PER_SQUARE`, `SLOW_SQUARES`, `AttackKind` quittent `CombatState` pour la classe qui s'en sert.
- [ ] Le suivi des tentatives d'Influencer sort de `Knowledge`.
- [ ] `Readying.next_ready_trigger` rend un résultat typé au lieu d'une paire non typée.

## R4 — CI plus rapide

- [ ] Le dossier `.godot/` importé est mis en cache.
