# Conception de l'écran de combat

Étude demandée par le commanditaire le 2026-12-09, après E6.1 : la barre de commandes du Guerrier ne tient plus qu'en petits caractères, avec six actions. Ses mots : « on voit bien que c'est pas tenable si on rajoute des options plus tard en fonction des PJ ». Ce document fait l'inventaire de ce que le joueur devra pouvoir faire et voir jusqu'à la 2.0, puis propose trois arborescences des commandes et une mise en page. Les maquettes suivent, sur la direction qu'il retiendra ; E6.2 (plateau et pions 32×32) attend ce choix, parce que la place du plateau en dépend.

Ses réponses du 2026-12-09 : souris et clavier, à égalité ; commandes en bas, sur le côté ou les deux, à proposer ; pas de jeu de référence, il juge sur les propositions.

## Ce qu'on garde, quelle que soit la direction

Les gestes directs restent les plus courts, et ne passent par aucun menu :

- clic sur une case : s'y déplacer (aperçu du chemin au survol) ;
- clic sur un ennemi : l'attaquer avec l'arme choisie (aperçu des chances au survol) ;
- clic droit sur un pion : sa fiche ; Alt maintenu : vue tactique ;
- Espace : fin du tour ; Échap : retour ;
- les questions du moteur (attaque d'opportunité, Chance, Inspiration, réaction) restent des questions, posées à la place des commandes, comme aujourd'hui.

Tout le reste passe par les commandes : c'est cette partie qui grossit avec les personnages.

## Inventaire

Sources : le SRD 5.2.1 (tableaux de classe, espèces, dons d'origine), `docs/freeport-decoupage.md` (prétirés, sorts retenus) et le moteur actuel. Les coûts : **A** action, **B** action bonus, **R** réaction, **M** dans le déplacement, **—** sans action. La fréquence est une estimation pour une partie de Freeport.

### Commun à tous les personnages (déjà dans le moteur)

| Entrée | Coût | Fréquence | Aujourd'hui |
| ------ | ---- | --------- | ----------- |
| Attaquer (choix de l'arme ; mains nues : Frapper, Agripper, Pousser) | A | chaque tour | bouton Attaque et son volet, ou clic sur l'ennemi |
| Attaque de la main secondaire (arme légère) | B | chaque tour pour Rollo et Alaina | proposée d'elle-même après la première attaque |
| Foncer, Se désengager, Esquiver, Se cacher | A | souvent | barre |
| Aider, Étudier, Influencer, Préparer, Utiliser | A | parfois | volet « Plus… » |
| Chercher, Magie (objet magique), Ramasser, Se relever, Se libérer, Relâcher | A ou M | selon la situation | barre, quand elles s'appliquent |
| Fin de tour | — | chaque tour | bouton et Espace |

Soit **16 entrées**, dont 6 de situation, avant toute capacité de classe.

### Par prétiré (Freeport), niveaux 1 et 2

| Prétiré | Niveau 1 | Ajouté au niveau 2 | En ligne de mire (niveau 3, *Terreur*) |
| ------- | -------- | ------------------ | ---------------------------------------- |
| **Thorgrim**, Clerc nain | 3 sorts mineurs (Flamme sacrée, Assistance, Épargner les mourants) ; 4 sorts préparés parmi Soins, Mot de guérison (B), Bénédiction, Éclair traçant, Injonction, Sanctuaire (B) ; 2 emplacements ; Initié à la magie (Acolyte) : 2 sorts mineurs et un sort gratuit une fois par jour | 5 sorts préparés, 3 emplacements ; Conduit divin (2 utilisations) : Étincelle divine (A), Renvoi des morts-vivants (A) | domaine (Vie), sorts de niveau 2 |
| **Rollo**, Guerrier gnome | 2 marteaux légers, arc court ; Combat à deux armes ; Second souffle (B, 2 utilisations) ; Attaquant sauvage (question) | Fougue (—, 1 utilisation) ; Esprit tactique (question, après un test raté) | Champion (passif) |
| **Alaina**, Roublarde humaine | 2 épées courtes, arbalète légère ; Attaque sournoise (passive) ; Vigilance (passive) ; Inspiration héroïque (question) | Ruse : Foncer, Se désengager ou Se cacher par une action bonus | Visée assurée (B) |
| **Malevir**, Ensorceleur elfe | 4 sorts mineurs (Trait de feu, Rayon de givre, Poigne électrique, et celui de la lignée elfique) ; 2 sorts préparés parmi Projectile magique, Bouclier (R), Mains brûlantes, Sommeil, Vague tonnante ; 2 emplacements ; Sorcellerie innée (B, 2 utilisations) | 4 sorts préparés, 3 emplacements ; Source de magie : 2 points de sorcellerie, créer un emplacement (B), convertir un emplacement (—) ; Métamagie : 2 options, choisies en lançant un sort | sous-classe, sorts de niveau 2 |

Le Guerrier et Tobin, les héros de la campagne des gobelins, restent au niveau 1 : le Guerrier ajoute Second souffle, Tobin rien.

### Le pire cas : Malevir au niveau 2

16 entrées communes, 4 sorts mineurs, 4 sorts, Sorcellerie innée, créer et convertir un emplacement : **27 entrées**, plus 2 options de Métamagie à proposer au moment de lancer un sort. Thorgrim au niveau 2 en compte environ 28. La barre actuelle en montre 9.

### Ce qui doit s'afficher en plus des commandes

Pour le personnage qui joue, et que la ligne d'aujourd'hui ne peut plus contenir (« Attaque s… », « Mains : Ar… ») :

- PV, CA, économie du tour (action, action bonus, réaction, déplacement) : déjà là ;
- emplacements de sorts par niveau (3 au niveau 2) ; points de sorcellerie ; utilisations de Conduit divin, Second souffle, Fougue, Sorcellerie innée ; Inspiration héroïque ; munitions ;
- Concentration (sur quel sort) : nouvelle avec G7 ;
- effets en cours (à terre, agrippé, caché, Bénédiction, Empoisonné, Effrayé…) ;
- mains (ce qu'il tient), arme choisie.

## Trois arborescences

Chacune est montrée avec Malevir au niveau 2, pendant son tour.

### A. Menu par verbe

Une liste courte et fixe ; chaque entrée ouvre une liste verticale. Une catégorie vide disparaît (Rollo n'a pas de Sorts).

```
1 Attaquer        ▸  Dague · Mains nues ▸ (Frapper, Agripper, Pousser)
2 Sorts           ▸  Sorts mineurs : Trait de feu, Rayon de givre, Poigne électrique, Prestidigitation
                     Niveau 1 (●●○) : Projectile magique, Mains brûlantes, Sommeil, Vague tonnante
3 Capacités       ▸  Sorcellerie innée (B, 2/2) · Source de magie ▸ (Créer un emplacement (B), Convertir un emplacement)
4 Actions         ▸  Foncer, Se désengager, Esquiver, Se cacher, Aider, Étudier, Influencer, Préparer, Utiliser
                     (en tête quand elles s'appliquent : Se relever, Ramasser, Se libérer, Chercher, Magie)
  Fin de tour
```

- Clavier : 1 à 4 ouvrent une catégorie, puis 1 à 9 choisissent ; Échap revient ; Espace finit le tour. Deux touches pour une action, comme aujourd'hui pour « Plus… ».
- Pour : grandit sans limite (les listes s'allongent vers le bas) ; tout en texte, ce qui va au 1-bit et à Silkscreen ; même forme pour les quatre prétirés.
- Contre : deux clics pour une action courante (Esquiver), là où la barre actuelle en demande un.

### B. Menu par coût

La même liste, rangée selon l'économie du tour du SRD. Une catégorie dépensée s'éteint.

```
1 Action          ▸  Attaquer ▸ (Dague, Mains nues ▸) · Sorts ▸ (mineurs, niveau 1) · Foncer, Se désengager… (comme A)
2 Action bonus    ▸  Sorcellerie innée · Créer un emplacement · (Alaina : Ruse ▸ Foncer, Se désengager, Se cacher)
3 Sans action     ▸  Convertir un emplacement · (Rollo : Fougue)
  Fin de tour
```

- Pour : apprend les règles en jouant ; on voit tout de suite ce qui reste à faire du tour.
- Contre : un même sort ou une même action peut se trouver à deux endroits (Mot de guérison en action bonus, Soins en action ; la Ruse d'Alaina double Foncer, Se désengager et Se cacher) ; « où est mon sort ? » demande de connaître son coût.

### C. Grille d'icônes

Toutes les entrées en icônes de 32 px, en pages par onglet (Armes, Sorts, Capacités, Actions), le nom dans l'infobulle ; touches 1 à 0 sur la page affichée.

- Pour : un clic par action, beaucoup d'entrées sous les yeux.
- Contre : une quarantaine d'icônes 1-bit à dessiner et à reconnaître ; tout repose sur l'infobulle, ce qui convient mal au clavier et au joueur qui découvre les règles.

### Recommandation : A, avec les coûts de B

Le menu par verbe, où chaque ligne porte son coût (A, B, R, —) et s'éteint quand ce coût est dépensé ; l'économie du tour s'affiche en tête du menu. On garde la recherche par verbe (« je veux lancer un sort ») et la leçon de B (« il me reste mon action bonus »). La Ruse d'Alaina s'écrit sur la ligne même : « Se désengager · A · B », deux boutons sur une ligne.

## Mise en page : deux colonnes, plus rien en bas

Ma recommandation, pour la question « en bas ou sur le côté » : **sur les côtés, des deux côtés**.

```
┌──────────────────────────── initiative ────────────────────────────┐
│ personnage qui joue │                                │ carte de jet │
│ PV, CA, tour        │                                │              │
│ ressources, effets  │            plateau             │ narration    │
│ ─────────────────── │                                │              │
│ menu (A)            │                                │ journal (J)  │
└─────────────────────┴────────────────────────────────┴──────────────┘
```

La raison est la taille des cartes. E6 dessine des cases de 64 px (pions 32×32 affichés ×2), et Freeport demande des salles de 6×6 à 10×10. En 1280×720, une barre en bas laisse au plateau environ 500 px de haut : une salle de 10 cases de haut y tombe à 50 px par case, ce qui casse le ×2. Sans barre en bas, il reste environ 640 px : 10 cases de 64. Les colonnes prennent la largeur, dont une salle carrée n'a pas besoin : une salle de 10×10 laisse 320 px à chaque colonne ; la carte des gobelins (12×8, 768 px de large) en laisse 256.

Ce que ça demande : des noms de 20 caractères au plus en grand dans une colonne de 256 px (« Renvoi des morts-vivants » en a 24 : il passe en petit ou s'abrège dans la liste, en entier dans l'infobulle) ; la fiche du personnage redevient un bloc de plusieurs lignes, ce qui règle aussi la ligne coupée d'aujourd'hui.

## Décisions du commanditaire (2026-12-09)

1. Direction A, menu par verbe, avec les coûts de B sur chaque ligne.
2. Deux colonnes, plus rien en bas.
3. Une sous-liste s'ouvre à la place du menu, avec un retour (« < Sorts », Échap) : le plateau reste entier.
4. Coûts sur une ligne du menu : une lettre dans une case (A, B, R ; C pour la Concentration) ; la fiche les écrit en toutes lettres, et le survol en donne la définition.
5. Un glossaire au survol, en cascade, comme dans Baldur's Gate 3 : un mot clé survolé ouvre sa définition, dont les mots clés s'ouvrent à leur tour. Survol seulement, sans bulle épinglée. Jalon E6.3, juste après les deux colonnes.

## Maquettes

Rendues par un scénario jetable sur le vrai combat (salle de 10×10, tir du Roublard, carte de jet), la colonne de gauche écrite à la main : Malevir et Alaina sont le Roublard renommé, leurs listes sont factices.

- `maquettes/colonnes-menu.png` : Malevir après son tir, menu principal. L'action dépensée est tramée sur la fiche et sur la ligne Attaquer.
- `maquettes/colonnes-sorts.png` : ses sorts ouverts à la place du menu, par niveau, avec les emplacements en cases ; Sommeil porte la Concentration (C) ; Bouclier, une réaction, est éteint pendant son propre tour.
- `maquettes/colonnes-actions.png` : les actions d'Alaina ; Foncer, Se désengager et Se cacher montrent l'action éteinte et l'action bonus disponible (la Ruse).

Ce qu'elles vérifient : le plateau de 10×10 en cases de 64 px (640×640) entre une colonne de 288 px et une de 320 px, marges de 8 px ; les noms de sorts en grand dans la colonne ; une liste de 12 lignes environ sous la fiche (Thorgrim au niveau 2 tient tout juste). Ce qu'elles ne montrent pas : la narration et l'aide du moment, prévues sous la carte de jet.

## Suite

Les jalons sont écrits dans `docs/plan-2.0.md` : E6.2 (deux colonnes), puis E6.3 (glossaire au survol), avant le plateau et les pions 32×32 (E6.4).
