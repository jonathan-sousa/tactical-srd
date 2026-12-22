# Testeurs agents

Des agents bêta-testeurs jouent une version du jeu sans rien connaître de son code, puis ouvrent des tickets. Ces tickets sont triés et traités sur la durée, comme ceux d'un joueur. Ils complètent le testeur humain sur les plantages, les blocages, les règles et les textes. Le plaisir et le rythme restent au commanditaire.

## Le cloisonnement

Le testeur reçoit seulement ces éléments :

- le jeu exporté, en version Linux ;
- le kit de `qa/` : `README.md` (sa marche à suivre), `qa.py` (le client du pont) et sa fiche de profil (`qa/profils/`) ;
- la liste des écarts volontaires aux règles (`docs/rules-deviations.md`), pour ne pas signaler une décision comme un bug.

Il ne clone pas le dépôt et ne lit ni le code ni les autres documents : c'est sa consigne. Ce cloisonnement est souple, choisi par le commanditaire. Le dépôt est public, rien ne l'empêche matériellement de le lire. Si des tickets trahissent une lecture du code, il faudra durcir : un environnement dont le réseau ne laisse passer que l'API GitHub.

## Le pont

Lancé avec `-- --qa`, le jeu écoute en local (127.0.0.1:47800) des commandes d'une ligne. Ce sont `screenshot`, `screen`, `click`, `move`, `scroll`, `key`, `report` et `version`, décrites dans `ui/qa_bridge.gd` et dans le kit.

Les gestes passent par `Input.parse_input_event`, comme ceux du système. Aucune commande ne lit l'état du jeu : le testeur ne sait que ce qu'un joueur voit.

`report` écrit le même paquet que F9 (`ui/bug_report.gd`) : capture, sauvegarde, dernier combat et fiche.

## Lancer une session

1. Choisir la version : une Release, ou l'export de `main` (workflow « Release » lancé à la main, artefact `projet-phenix-<version>`).
2. Créer une session cloud **sans le dépôt** (`create_session` sans `source_url`), avec cette mission :

```text
Tu es bêta-testeur du jeu Projet Phénix. Récupère ton kit et lis-le en entier avant tout :
  curl -sO https://raw.githubusercontent.com/jonathan-sousa/tactical-srd/main/qa/README.md
  curl -sO https://raw.githubusercontent.com/jonathan-sousa/tactical-srd/main/qa/qa.py
  curl -sO https://raw.githubusercontent.com/jonathan-sousa/tactical-srd/main/qa/profils/<profil>.md
Ton profil : <profil>. Le jeu : <commande de téléchargement>.
Ta mission : <ce qu'il explore : une partie de l'histoire, un écran, une rencontre>.
Budget : environ <durée> de jeu, cinq tickets au plus. Ne clone pas le dépôt et n'en lis pas le code.
```

3. Créer une fois les labels `qa`, `qa:arbitre` et `qa:casseur`.

## Trier

Chaque nouveau ticket `qa` se rejoue avant d'être traité :

- Rejouer le combat du paquet : `godot --path . -- --replay=<last_combat.json>`, ou la sauvegarde copiée à la place de `user://save_1.json`, en suivant les étapes du ticket.
- Classer le ticket :
  - **confirmé** : une PR qui le corrige, avec le test qui le reproduit ; elle ferme le ticket. Ces tickets suivent la règle habituelle : fusion à CI verte.
  - **non reproductible** : commenter ce qui a été essayé, puis fermer.
  - **doublon** : lier l'original, puis fermer.
  - **écart voulu** : citer la ligne de `docs/rules-deviations.md`, puis fermer.
  - **ressenti** : le confier au commanditaire, sans trancher.
- Un faux positif récurrent (une règle mal comprise, une capture mal lue) se corrige dans le kit, pour les sessions suivantes.
