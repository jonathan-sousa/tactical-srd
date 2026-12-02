# Plan solidité, version 1.7.3

Suites de la revue de la 1.7.2 : publication sûre, sauvegardes protégées par des tests, scène de combat sans Callables. Aucun changement de gameplay : le jeu doit se comporter exactement comme en 1.7.2.

On coche chaque case au fil de l'eau, dans la PR du jalon concerné.

## Décisions

- Les trois jalons sortent ensemble en 1.7.3, avec tag et release.
- Les sommes SHA-512 de Godot et des modèles d'export sont écrites en dur, relevées une fois dans le `SHA512-SUMS.txt` officiel de la version : rien ne change sans commit, comme pour les actions épinglées par SHA. On les met à jour en même temps que la version de Godot.
- Méthode : une branche et une PR par jalon vers `main`, fusionnée par rebase après CI verte. Plan court et validation avant chaque jalon (AGENTS.md).

## État de départ (revue du 2 décembre 2026)

- Une release peut être publiée sans que les tests passent : `release.yml` ne dépend pas de `tests.yml`, et son job unique a le droit d'écriture, même sur une PR.
- Godot et les modèles d'export sont téléchargés sans vérification de somme, puis mis en cache sous une clé qui ne change jamais.
- Le démarrage du jeu en CI passe par `tee` sans `pipefail` : un plantage muet passerait.
- Format des enregistrements de combat : seul l'aller-retour `encode(decode(x))` est testé, rien ne le compare à un fichier écrit par une version précédente ; rien ne vérifie que chaque action qui déclare un `RECORD` est dans la table de `CombatRecord`.
- `CombatState.release()` n'est testé qu'appelé à la main, pas depuis la vraie scène.
- La scène de combat passe par 31 Callables non typés et une quarantaine de propriétés relais ; les tests de scène lisent 49 fois des propriétés privées par leur nom.
- Doc : le README décrit une CI « à chaque push, sur toutes les branches », `architecture.md` ne cite pas toutes les classes de règles, le modèle de PR n'a pas de case pour le lint.

## S1 — Publication sûre

- [x] Action composite `.github/actions/setup-godot` : téléchargement de Godot (et des modèles d'export sur demande), sommes SHA-512 vérifiées avant toute extraction, cache dont la clé contient la somme. Seul endroit où figurent la version de Godot et ses sommes.
- [x] `tests.yml` appelable par un autre workflow (`workflow_call`) ; il ne se lance plus sur les tags, c'est la release qui l'appelle.
- [x] `release.yml` en trois jobs : `checks` (tests et lint, par `tests.yml`), `export` en lecture seule, `publish` seul à écrire, sur un tag seulement et après les deux autres.
- [x] Démarrage du jeu en CI : code de sortie de Godot pris en compte (`pipefail`).
- [x] Doc : README (déclencheurs de la CI, lint, fuites), modèle de PR (case `scripts/lint.sh`), `architecture.md` (toutes les classes de règles).

## S2 — Sauvegardes protégées

- [x] Enregistrements de référence écrits par la 1.7.1 : une entrée par type d'action, et un combat complet avec son résultat.
- [x] Tests : chaque entrée de référence se relit et se réécrit à l'identique ; le combat de référence se rejoue jusqu'au même résultat ; chaque action qui déclare un `RECORD` est dans la table de `CombatRecord`.
- [x] Test de la vraie scène : la quitter pendant une question en suspens libère l'état du combat.
- [x] `docs/srd-tests.md` vérifiée par un test (chaque test cité existe).
- [x] `architecture_test` : aucun script de `rules/` ne cite un autoload ni une classe de `ui/`.
- [x] `Combatant.free_hands()` et `Grappling.free_hands()` : un seul nom pour un seul sens.

## S3 — Scène de combat sans Callables

- [x] `PlayerOptions` : les lectures pures du joueur (tour du joueur, action d'un clic, pion ennemi d'une case, cases des pions, armes du volet Attaque, action d'un bouton, gestes et cibles d'Interagir, Ramasser, Lâcher prise, Magie, Aider, Influencer, Étudier), en fonctions statiques qui reçoivent la session.
- [x] Références typées entre composants (`@export`, réglées dans `combat.tscn`) et vers le contrôleur (`CombatController.perform`, `command`) : plus aucun Callable de service dans `CombatSession` (il ne reste que `action_factories`, les fonctions qui construisent l'action de chaque bouton), plus de relais `## Service`.
- [x] « Assommer » et l'action d'un bouton ne font plus l'aller-retour par le contrôleur.
- [x] Plus de propriétés relais : contrôleur et composants écrivent `session.player`, `session.busy`…
- [x] Tests de scène par les types (`CombatController`, sa session, ses composants), sans accès par nom ; test d'une scène chargée : toutes les références et toutes les vues de la session.
- [x] `_wire_components` arrête `_ready` si un composant manque ; relais `_set_hint` qui attendaient pour rien supprimés ; commentaires de `_wait` et de `_notification` remis en place.

## Clôture de la 1.7.3

- [x] `CHANGELOG.md` : section 1.7.3.
- [x] Version 1.7.3 dans `project.godot` et `export_presets.cfg` (`1.7.3.0`).
- [x] Tests (863, aucune fuite), lint, démarrage sans avertissement, scénario d'exemple (9 vérifications) ; trois parties de démo (graines 42, 7 et 1234) identiques ligne à ligne à celles de la 1.7.2.
- [x] PR #26, fusion, tag `v1.7.3`, release « Projet Phénix 1.7.3 » (archives Windows et Linux), publiée par la nouvelle chaîne : tests et lint, export, puis publication.
