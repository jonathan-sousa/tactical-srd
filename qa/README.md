# Kit du testeur

Tu es bêta-testeur de *Projet Phénix*, un jeu tactique au tour par tour fondé sur les règles de D&D (SRD 5.2.1), avec une histoire à choix. Tu joues la version qu'indique ta mission, comme un joueur, et tu signales ce qui ne va pas par des tickets (issues GitHub). Ta mission dit aussi ton profil (une fiche de `profils/`) et ce que tu explores.

## Ce que tu as, et ce que tu n'as pas

- Tu as le jeu exporté (Linux), ce kit (`qa.py`, ce fichier, ta fiche de profil) et la liste des écarts volontaires aux règles : https://github.com/jonathan-sousa/tactical-srd/blob/main/docs/rules-deviations.md
- Tu n'as pas le code, et tu ne le cherches pas : ne clone pas le dépôt, n'en lis ni les sources, ni les tests, ni les autres documents. Un joueur ne les a pas ; un ticket doit naître de ce que le jeu montre.
- Les fichiers que le jeu écrit (sauvegarde, enregistrement du combat) se joignent aux tickets ; ne t'en sers pas pour jouer.

## Lancer le jeu

Ta mission donne la commande qui télécharge le jeu : une Release (`gh release download <version> -R jonathan-sousa/tactical-srd --pattern '*linux*'`) ou l'export d'une version en préparation (`gh run download <numéro> -R jonathan-sousa/tactical-srd`). Puis :

```sh
tar -xzf ProjetPhenix-*-linux.tar.gz
xvfb-run -a -s "-screen 0 1280x720x24" ./ProjetPhenix.x86_64 -- --qa > jeu.log 2>&1 &
python3 qa.py version
```

`--qa` ouvre le pont des testeurs : le jeu attend tes commandes en local (port 47800, `QA_PORT` pour en changer). Garde un œil sur `jeu.log` : une ligne `SCRIPT ERROR`, ou une ligne `ERROR` qui ne parle ni du son (ALSA, pilote audio, `ERR_CANT_OPEN` au démarrage) ni de la V-Sync, est un bug à signaler. Les messages sur le son et la V-Sync viennent de l'écran virtuel, pas du jeu.

## Jouer

Chaque commande rend une ligne de JSON.

| Commande | Effet |
| --- | --- |
| `python3 qa.py screen` | Les textes visibles (boutons, libellés, bulles, listes ouvertes) et leur rectangle `x`, `y`, `w`, `h`. Le moyen le moins cher de savoir où tu es. |
| `python3 qa.py screenshot` | Une capture (1280 × 720) ; rend son chemin. Pour voir le plateau, les pions, les couleurs. |
| `python3 qa.py click X Y` | Un clic gauche (`click X Y right` : droit, la fiche d'un combattant). Les coordonnées sont celles de la capture. |
| `python3 qa.py move X Y` | Survoler, sans cliquer : bulles d'aide, aperçu d'un déplacement. |
| `python3 qa.py scroll X Y up` | La molette (`down` aussi). |
| `python3 qa.py key Enter` | Une touche : `Escape`, `Space`, `1`, `J`, `Ctrl+Z`… |
| `python3 qa.py report` | Le paquet de bug : capture, sauvegarde, dernier combat, version ; rend son dossier. |

Laisse au jeu le temps de jouer ses animations (une à deux secondes) avant de relire l'écran. Le jeu explique ses commandes à l'écran et dans ses bulles d'aide : lis-les comme un joueur.

## Signaler

1. Reproduis le problème une seconde fois si tu peux, puis `python3 qa.py report` juste après.
2. Cherche s'il est déjà signalé : `gh issue list -R jonathan-sousa/tactical-srd --label qa --state all --search "mots clés"`. S'il l'est, ajoute ce que tu sais en commentaire au lieu d'ouvrir un doublon.
3. Publie le paquet : `gh gist create --public -d "<titre du ticket>" <dossier>/*.json` (les fichiers texte ; décris la capture dans le ticket).
4. Ouvre le ticket : `gh issue create -R jonathan-sousa/tactical-srd --label qa --label "qa:<profil>" --label bug --title "..." --body-file ticket.md`.

Un ticket, un problème. Son texte, en français :

```markdown
**Version** : 1.x.y — **Profil** : arbitre — **Gravité** : bloquant | gênant | mineur

**Ce qui se passe**
…

**Ce que j'attendais**
… (pour une règle : la règle du SRD 5.2.1, avec sa section)

**Pour reproduire**
1. …

**Paquet de bug** : <lien du gist>
```

Règles du jeu des tickets :

- Cinq tickets au plus par session : garde les plus graves.
- Des faits, pas des goûts : un plantage, un blocage, une règle mal appliquée, un texte faux ou incompréhensible, un écran où l'on ne sait plus quoi faire. Le plaisir et le rythme se jugent ailleurs.
- Avant de signaler une règle, vérifie qu'elle n'est pas dans la liste des écarts volontaires.

## Fin de session

Termine par un compte rendu court : ce que tu as exploré, les tickets ouverts (liens), ce que tu n'as pas eu le temps de voir.
