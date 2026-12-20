# Feuille de route 2.0 : « Mort à Freeport »

Le prototype (1.8.6) a un moteur de combat SRD 5.2.1 solide et testé, mais un contenu de démonstration : deux personnages de niveau 1, deux monstres, deux cartes, une histoire en ligne droite. La 2.0 en fait un jeu : une campagne solo tirée d'une aventure déjà écrite, des passages hors combat façon livre-jeu (texte, choix, jets de dés), un rendu à l'encre de Chine et une interface de combat lisible.

Ce document est une feuille de route, pas un plan d'exécution : chaque jalon reçoit son plan court avant d'être lancé, et sa validation avant le suivant, comme le veut `AGENTS.md`. On coche chaque case au fil de l'eau, dans la PR du jalon concerné.

## Décisions (7 décembre 2026)

- Aventure : *Mort à Freeport* (*Death in Freeport*, Chris Pramas, Green Ronin Publishing), ses trois parties, pour la 2.0. *Terreur à Freeport* puis *Démence à Freeport* ensuite.
- Diffusion : jeu gratuit et open source, pour le commanditaire et quelques amis. Le dépôt peut passer en privé si la suite de la trilogie l'exige.
- Groupe : les quatre personnages prétirés de l'aventure, convertis aux règles du SRD 5.2.1.
- Hors combat : livre-jeu ; la ville sert de point d'attache entre les scènes.
- Rendu : encre de Chine en noir et blanc, dans l'esprit de John Blanche et de Russ Nicholson, et le 1-bit de World of Horror. Partout : récit, plateau, pions, interface. Choisi sur la planche d'essai (E1) : le 1-bit tramé façon World of Horror, avec des polices pixel ; maquettes de référence dans `docs/maquettes/`. Revu le 8 décembre sur une seconde planche faite avec de vrais assets (E1 bis) : le crayonné, jugé « un peu brutal », est abandonné pour du pixel art 1-bit net en 32×32, deux couleurs et une trame de Bayer à gros points.
- Illustrations : domaine public par défaut ; images générées par le commanditaire pour les scènes clés où rien ne convient.
- Interface : à refaire. Elle est fouillis, on suit mal les tours (qui joue, qui fait quoi), les dés manquent de présence.
- Livraison : plusieurs versions jouables successives, pour juger le ressenti à chaque étape.
- Noms : la ville s'appelle Freeport et les personnages gardent leur nom ; le jeu garde son propre titre.

## Droits

- L'édition True20 de *Death in Freeport*, offerte par l'éditeur sur son index officiel de fichiers gratuits, déclare dans ses crédits : « The following is Open Gaming Content: all text after the Death in Freeport header on page 9. » Le texte de l'aventure se reprend donc sous licence OGL 1.0a.
- Ce que l'OGL demande : joindre son texte et ses mentions de copyright (section 15), désigner notre adaptation comme contenu ouvert, ne pas se servir des marques « Death in Freeport » et « Freeport: The City of Adventure » comme titre ou comme argument. Le dessin du Signe jaune (© 1986 Kevin A. Ross) n'est pas repris.
- Les règles restent celles du SRD 5.2.1 (CC-BY-4.0) : on convertit les rencontres, on ne reprend pas les règles True20.
- À vérifier en M0 : la page imprimée où commence le contenu ouvert, et les prétirés fournis.
- À vérifier avant la suite : les déclarations de *Terreur* et de *Démence à Freeport*, que l'éditeur n'offre pas et que nous n'avons pas lues. Le contenu de la campagne vit dans un dossier à part (`data/campaigns/freeport/`), pour pouvoir passer dans un dépôt privé sans toucher au moteur.
- Écarté : toute aventure de Wizards of the Coast (*La Forge de la Fureur*, *Lost Mine of Phandelver*). Leur politique de contenu de fans dit : « Don't use Wizards' IP in other games. »
- Pistes de repli, vérifiées : les modules de Basic Fantasy RPG (*Morgansfort*, *The Chaotic Caves*), texte et cartes sous CC BY-SA 4.0, illustrations exclues.

## Garde-fous de conception

Le moteur de règles vit indépendamment de l'aventure : on doit pouvoir écrire un nouveau scénario sans modifier les règles, sauf si elles sont incomplètes.

- Une campagne n'est que du contenu : un dossier `data/campaigns/<id>/` (passages, rencontres, cartes, personnages, monstres, illustrations). En ajouter une, c'est ajouter un dossier ; aucun script de `rules/`, `autoload/`, `scenes/` ou `ui/` ne cite l'identifiant d'une campagne, d'un passage, d'un lieu ou d'un personnage.
- Une règle n'entre dans `rules/` que parce qu'elle manque au SRD 5.2.1 tel que le jeu l'implémente, jamais parce qu'une scène en a besoin telle quelle. Si l'aventure demande un cas particulier, on l'exprime avec les effets et les conditions du récit ; s'ils ne suffisent pas, on ajoute une brique générale, testée sans l'aventure.
- Une créature propre à l'aventure (les hommes-serpents) est une fiche de contenu, faite de capacités que le moteur connaît. Une capacité nouvelle s'écrit comme n'importe quelle capacité du SRD, sous un nom qui ne doit rien à Freeport.
- La preuve par deux : l'histoire des gobelins devient une première campagne, Freeport la seconde, sur le même moteur. Un test d'architecture vérifie que rien hors de `data/campaigns/` ne cite leur contenu, et un test joue une campagne minuscule de test, écrite dans `tests/fixtures/`.
- Les tests de règles ne dépendent d'aucune campagne : ils construisent leurs fiches et leurs rencontres eux-mêmes, comme aujourd'hui.

## Quatre versions

L'ordre suit trois raisons. L'interface d'abord, pour que la magie et le récit naissent dans la nouvelle mise en page au lieu d'alourdir l'ancienne. Le moteur de récit avant la magie, parce qu'il n'en dépend pas et que l'écriture du contenu peut alors commencer tôt. Freeport en dernier, parce que ses prétirés demandent la magie.

| Version | Thème | Ce que le joueur voit |
| ------- | ----- | --------------------- |
| 1.9.0 | Encre et lisibilité | Le jeu actuel dans le nouveau style, avec la carte de jet et des tours lisibles |
| 1.10.0 | Livre-jeu | L'histoire des gobelins rejouée avec des choix, des tests et un repos long |
| 1.11.0 | Magie et groupe de quatre | Les quatre prétirés de niveau 1, sorts compris, en escarmouche |
| 2.0.0 | Mort à Freeport | L'aventure en trois parties, niveaux 1 et 2 |

Vérification commune à chaque jalon : `GODOT_BIN=/usr/local/bin/godot bash scripts/test.sh` et `bash scripts/lint.sh` sortent en 0, `godot --headless --path . --quit-after 30` n'affiche ni erreur ni avertissement, les enregistrements et les sauvegardes de référence se relisent et se rejouent, et les scénarios se jouent dans la vraie scène (`bash scripts/scenario.sh`), avec des captures en 1280×720, 1440p et 4K quand l'écran change. Le ressenti (rythme, clarté, plaisir) est jugé par le commanditaire à chaque version.

### M0 — Lecture de l'aventure (avant tout code)

- [x] Lire l'édition True20 en entier ; vérifier la page où commence le contenu ouvert.
- [x] Écrire le découpage (`docs/freeport-decoupage.md`) : scènes, choix, tests, combats, lieux, monstres, objets, prétirés, et où tombent les niveaux 2 et 3.
- [x] Lister ce que l'aventure exige des règles (lumière et vision dans le noir, cartes plus grandes que l'écran, or et achats) et décider pour chacun : fait, simplifié et consigné dans `docs/rules-deviations.md`, ou remis.
- [x] Vérifier dans le SRD 5.2.1 les blocs de monstres utilisables (Bandit, Tough, Pirate, Cultist, Skeleton…) ; les créatures propres à l'aventure (hommes-serpents) sont converties de son texte ouvert.
- [x] Validation du découpage par le commanditaire, et ses six décisions (fin de `docs/freeport-decoupage.md`).

### 1.9.0 — Encre et lisibilité

Présentation seule, règles intactes : les journaux de démo des graines 42, 7 et 1234 restent identiques ligne à ligne.

Publiée le 16 décembre 2026 (tag `v1.9.0`, release « Projet Phénix 1.9.0 »), sur son go du même jour.

- [x] **E1 Repères et planche d'essai.** Les trois parties de démo gardées par un test, captures de l'écran actuel. Quatre directions maquettées (Blanche, Nicholson, World of Horror, Junji Ito) ; le commanditaire a retenu World of Horror, en crayonné (`docs/maquettes/`). E1 bis (8 décembre) : seconde planche dans la vraie scène de combat, avec des packs libres (Kenney 1-Bit, Urizen, DawnLike) et une illustration de Howard Pyle tramée ; retenu : la variante World of Horror à deux couleurs et trame à gros points, avec des pions en 32×32 (essai sur les packs CC0 « 1-Bit Doom… »).
- [x] **E2 Plateau à l'échelle.** `BoardView.CELL_SIZE` devient une mesure calculée ; les tailles du plateau et des pions s'en déduisent (`scenes/combat/board_view.gd`, `token_view.gd`). La base logique reste 1280×720 : l'image 1-bit se calcule à cette taille et s'agrandit sans lissage, ×2 en 1440p et ×3 en 4K (étirement par le viewport, échelle entière) ; les polices pixel restent à leur taille native ou à son double.
- [x] **E3 Mise en page.** Le panneau de droite disparaît : la fiche du personnage actif rejoint la barre de commandes (en bandeau d'une ligne au-dessus d'elle : à côté, les boutons n'auraient plus la place de leur nom en 1280×720), le journal devient un tiroir, une ligne de narration remplace la ligne d'aide, le plateau prend la largeur (`scenes/combat/combat.tscn`, `combat_hud.gd`, `combat_session.gd`). Les réglages « Choix en combat » (une ligne par capacité, qui nomment le Roublard et le Guerrier) deviennent un seul réglage, valable pour tout personnage : « me demander » ou « décider pour moi ». Il ne se change que dans la page des réglages et vaut pour toute la partie ; la fenêtre de décision ne propose rien de plus. Le fichier des réglages change par migration, avec un fichier de référence. Un réglage « Remplir l'écran » étire l'image en 1080p (décision du 2026-12-07 : échelle entière par défaut).
- [x] **E4 Carte de jet.** Un composant partagé dans `ui/`, joué par `EventPlayer` à la place des appels à `LastRollPanel.show_roll` : la difficulté en grand, le d20 tombe, chaque bonus s'ajoute en étiquette, le total, un tampon Réussi ou Raté ; deux dés pour l'avantage. Le détail des bonus vient d'une question pure posée aux règles (tests d'abord), jamais recalculé par l'écran. Rythme réglé par `Settings.pace()`, passable d'un clic. Fait : `RollCard` et `RollCardTexts` dans `ui/`, `BonusPart` dans `rules/dice/`. Les jets des ennemis y passent aussi ; les soins et les projectiles magiques, sans d20, n'y montrent que leur phrase.
- [x] **E5 Tours lisibles.** Bandeau de tour (`EventPlayer._on_turn_started`), pion actif mis en valeur, action ennemie annoncée avant d'être jouée (intention et cible entourée). Jamais par le journal, pour ne pas changer les journaux de démo. Fait : `TurnBanner` sur le plateau, `TurnTexts` pour l'intention, onde sous le pion actif. L'annonce occupe la pause qui précédait déjà chaque action ennemie : elle ne coûte pas de temps, et les déplacements s'annoncent aussi, sans réglage. Attendre un clic avant chaque action ennemie existait déjà (vitesse « Pas à pas ») : pas de nouveau réglage (questions de Jonathan du 2026-12-08).
- [x] **E6 Habillage 1-bit, pixel art 32×32.** Ce que le joueur voit change entièrement ; les règles et les journaux de démo ne bougent pas.
  - En cinq temps, une PR chacun : E6.1 filtre, polices et thème (fait, PR #102) ; E6.2 écran de combat en deux colonnes (fait, PR #104) ; E6.3 glossaire au survol (fait, PR #105) ; E6.4 plateau et pions 32×32 (fait, PR #108) ; E6.5 couleurs en formes (fait, PR #109). E6.2 s'est ajouté après E6.1, quand la barre de commandes du Guerrier n'a plus tenu qu'en petits caractères : l'étude et ses maquettes sont dans `docs/conception-combat.md`.
  - E6.2, écran de combat en deux colonnes (décisions du 2026-12-09) : plus rien sous le plateau. À gauche, la fiche du personnage qui joue, sur plusieurs lignes (PV, CA, économie du tour, ressources, mains, effets), puis un menu par verbe : Attaquer, Sorts, Capacités, Actions, Fin de tour ; une catégorie vide disparaît. Une sous-liste s'ouvre à la place du menu, avec un retour ; chaque ligne porte son coût et s'éteint quand il est dépensé ; une action prenable par deux coûts (la Ruse) les porte tous deux. Clavier : 1 à 9 sur la page affichée, Échap pour revenir, Espace pour finir le tour. Les questions du moteur passent dans la même colonne. À droite : la carte de jet, la narration et l'aide du moment. Une salle de 10×10 tient en cases de 64 px. Sur une ligne du menu, chaque coût est une lettre dans une case (A action, B action bonus, R réaction, C Concentration), éteinte une fois dépensée ; la fiche les écrit en toutes lettres (décision du 2026-12-09).
  - E6.3, glossaire au survol, en cascade (demande du commanditaire, 2026-12-09, sur le modèle de Baldur's Gate 3) : un mot clé survolé (Avantage, À terre, Action bonus, Attaque d'opportunité…) ouvre une bulle qui le définit ; les mots clés de la bulle s'ouvrent à leur tour, à côté, et la chaîne se referme quand la souris s'en éloigne. Survol seulement, pas de bulle épinglée (décision du 2026-12-09). Une bulle réutilisable dans `ui/` (liens d'un texte enrichi) ; une fiche `.tres` par mot, sa définition adaptée du glossaire des règles du SRD 5.2.1 (CC-BY 4.0), ses renvois ; environ 60 à 80 mots au départ (conditions, actions, termes du combat, propriétés et bottes d'armes, capacités des personnages). Branchée sur le menu et ses coûts, la fiche, les infobulles des actions et des armes, la carte de jet et le journal ; le livre-jeu s'en servira. Un test vérifie que chaque renvoi existe. Réalisé avec 83 mots, tous soulignés partout où ils apparaissent (décision du 2026-12-10) ; la bulle d'une ligne du menu reste ouverte le temps d'y amener la souris.
  - Filtre plein écran : un shader écrit pour le projet (pas d'addon) ramène chaque pixel à deux couleurs, crème sur noir, par sa luminance ; les gris deviennent une trame de Bayer 4×4 à points de 2 px (un pixel d'un sprite agrandi ×2). Points noir et blanc réglés pour que les fonds de l'interface restent noirs. Le même filtre donne leur grain aux illustrations.
  - Pions (E6.4) : sprites 1-bit de 32×32, affichés ×2 dans des cases de 64 px, silhouette noire bordée de clair. Point de départ : les packs CC0 « 1-Bit Doom… » de B77345-100 (OpenGameArt), remplaçables un à un par des sprites du commanditaire, dessinés ou tirés d'images générées (réduites puis tramées par la même chaîne). `TokenView` dessine le sprite à sa taille entière (au lieu de 48 px pour 16 px). Alliés et ennemis se distinguent par une forme sous le pion (cercle, contour dentelé), plus par la couleur.
  - Décor en 32×32 : sol, arbres, broussailles, murets ; à composer à partir des tuiles des packs, redessinées à cette taille. La grille, que le filtre efface aujourd'hui, est dessinée exprès (repères aux coins des cases). Réalisé (2026-12-14) sur un sol noir (sa décision : celui de la maquette) : les packs Doom ont peu de nature, le décor vient donc du 1-Bit Pack de Kenney, tuiles de 16 px agrandies ×2 par Scale2x.
  - Taille des cases : un multiple de 32, 64 px par défaut, 32 px si la carte ne tient pas ; au-delà, le défilement prévu pour les cartes de Freeport. Décision du 2026-12-14 : la carte des gobelins (12×8) passe en cases de 32 px dans une fenêtre de 1280×720.
  - Plein écran (décision du 2026-12-10, entre E6.3 et E6.4) : l'image remplit l'écran sans bande et sans déformer ses pixels, à l'échelle 1 (décision du 2026-12-11 : la taille de l'interface ou un zoom se régleront plus tard, même si tout est petit sur un grand écran) ; les colonnes gardent leur largeur, le plateau prend le reste. L'option « Remplir l'écran » (pixels inégaux) disparaît.
  - Lisibilité (décision du 2026-12-14, après la planche des polices et des cartouches, entre E6.3 et E6.4) : Pixel Operator 16 (CC0) pour les textes longs, Silkscreen pour le court ; cartouche en deux niveaux, une bulle courte au survol (bouclier de CA, PV ou état et barre, pictogrammes des effets, chance de toucher en grand) et une carte au clic droit (caractéristiques en grille, sauvegardes maîtrisées en négatif). Le cœur et la botte de la maquette sont abandonnés au profit des mots « PV » et « Vitesse ».
  - Polices pixel Press Start 2P et Silkscreen (OFL), thème, pictogrammes. L'interface parle aujourd'hui par la couleur (coûts, PV, humeur des jets, camps) : chaque usage reçoit une forme (rond, losange, triangle, hachures du bouton épuisé), après un audit couleur par couleur. Audit du 2026-12-14 : le filtre ne garde que la clarté, donc toutes les couleurs vives sortent du même crème. Réalisé (plan approuvé le 2026-12-15) : menace en dents de scie, portée de Foncer en pointillés, pictogramme Caché sur les cases pour se cacher, pictogrammes des effets sur les pions, barre de PV d'une seule encre, anneau du camp dans les pastilles d'initiative et le bandeau de tour, jets contre la mort pleins ou barrés, « ▼ » devant un refus. Laissés tels quels : le nom coloré dans les bulles (le pion porte son anneau, la carte dit « allié » ou « ennemi »), le texte discret (tramé, il serait illisible), les constantes de couleur (E7 en décidera).
  - Chaque asset entre avec sa licence dans `assets/CREDITS.md`.
- [x] **E7 Palettes** (PR #110). Les deux couleurs du filtre au choix dans les options, comme dans World of Horror (crème sur noir par défaut, puis quelques couples : ambre, vert, sépia…). Le fichier des réglages change par migration, avec un fichier de référence. Essayée en E1 bis et proposée en option : une palette sépia à quatre tons, avec un rouge réservé aux ennemis.
  - Réalisé (plan approuvé le 2026-12-15) : cinq couples, Crème sur noir (par défaut), Ambre, Vert phosphore, Sépia, Papier (l'inverse du défaut). Les fenêtres, qui échappent au filtre (infobulles, listes déroulantes, confirmation du menu), prennent les couleurs de la palette par le thème ; le fondu entre deux écrans passe sous le filtre, tramé dans la palette. Les autres constantes de couleur (or, vert, violet…) restent telles quelles : le filtre n'en lit que la clarté.
  - Écart au plan : pas de migration. La version 2 du fichier des réglages n'est pas encore publiée (elle sort avec la 1.9.0) : la clé `display/palette` s'y ajoute, absente ou inconnue elle donne la palette par défaut. Le fichier de référence de cette version est écrit, pour que la 1.10.0 la relise.
  - Laissée hors de la 1.9.0 (sa décision du 2026-12-15) : la palette sépia à quatre tons avec un rouge pour les ennemis.

### 1.10.0 — Livre-jeu

Sauvegarde v7, par migration, avec un fichier de référence écrit par la 1.9.0.

Publiée le 18 décembre 2026 (tag `v1.10.0`, release « Projet Phénix 1.10.0 »), sur son go du même jour.

- [x] **L1 Test de compétence hors combat** (PR #112). `SkillCheck` dans `rules/story/`, sur `PartyMember` et `CharacterDef`, sur le modèle de `ShortRest.take`. Il réutilise `D20Test` (chance, réussite, relances), `CharacterDef.skill_bonus` et `AdvantageResolver.combine`. Chance du Halfelin, Inspiration héroïque et Aider restent fidèles au SRD ; un test de parité joue les mêmes dés par le chemin du combat et par celui du récit.
  - Décisions du 2026-12-16 : le joueur choisit qui fait le test (la chance de chacun affichée) ; un allié qui maîtrise la compétence aide d'office, sauf si le passage impose d'agir seul ; le réglage « Choix en combat » vaut aussi pour la Chance et l'Inspiration du récit, et sera renommé « Choix pendant les jets » avec l'écran du récit (L3), sans changer la clé du fichier.
  - Réalisé : `SkillCheck` pose lui-même ses deux questions (Chance, puis Inspiration après un échec) au lieu des fenêtres du combat, qui attendent une action de combat ; `D20Test` accepte de n'avoir pas de combattant. Hors combat, aider ne coûte rien (`docs/rules-deviations.md`).
- [x] **L2 Passages et choix** (PR #113). `PassageDef` (texte, illustration, effets, choix), `ChoiceDef` (conditions, test, cible en cas de réussite et d'échec), `StoryEffect` (variable, objet, dégâts ou soins, combat, repos). Un passage par fichier `.tres`. État pur `StoryRun` dans `rules/story/`. Pas de langage d'expressions. Un parcours automatique prouve que l'histoire se termine.
  - Décisions du 2026-12-16 : un test raté fait continuer l'histoire (chaque test a sa suite d'échec, sans relance) ; un choix dont une condition manque est caché.
  - Réalisé : `CampaignDef`, `PassageDef`, `ChoiceDef`, `StoryCondition` (drapeau levé, baissé, objet porté), `StoryEffect` (drapeau, objet donné, repos court) ; `StoryRun` et `StoryCheck` dans `rules/story/`, sur une campagne d'essai dans `tests/fixtures/campaign/`. Deux écarts au plan : le combat est porté par le passage (une victoire, une défaite facultative, sinon l'écran de défaite) et non par un effet, puisqu'il choisit la suite ; les dégâts et les soins hors combat attendent L4, avec les pièges (la question des 0 PV hors combat s'y pose).
- [x] **L3 Scène de récit** (PR #114). `scenes/story/` remplace `scenes/dialogue/` (frappe du texte, historique et saut repris), dans le style encre, avec la carte de jet. L'histoire des gobelins est convertie telle quelle, puis enrichie de quelques choix et tests. `StoryStep` est remplacé. L'histoire des gobelins devient la première campagne, dans son dossier ; ses rencontres et ses fiches restent lisibles par leur identifiant, les enregistrements de référence en dépendent. Le garde-fou d'architecture des campagnes arrive avec ce jalon.
  - Décisions du 2026-12-17 : un passage est une suite de répliques (orateur et portrait), pas de la prose ; deux ajouts à l'histoire des gobelins : fouiller les caisses (Perception DD 10, un échec fait partir sans la baguette) et, avant la bande, monter tout droit ou longer la crête (Discrétion DD 12, seul le récit change).
  - Réalisé : `scenes/story/` (`StoryScreen`) ; campagne `data/campaigns/goblins/` (huit passages) ; `GameState` sur `StoryRun` ; sauvegarde v7 (migration v6, fichier `save-v7-1.10.0.json`) ; réglage « Choix pendant les jets » ; garde-fou `tests/data/campaigns_test.gd`, et `StoryCheck` au démarrage. Écart au plan : un passage porte à la fois ses répliques et son combat, si bien que l'introduction mène directement à l'embuscade (plus de passage `goblin_ambush` : une sauvegarde v6 arrêtée là reprend à l'introduction).
- [x] **L4 Dés, repos long, point d'attache** (PR #115 à #117). Les dés du récit se déduisent d'une graine et d'un compteur sauvegardés (aujourd'hui `GameState.rest_dice` n'est pas sauvegardé) ; repos long ; écran des lieux ; bourse du groupe et choix qui coûtent (pas de marchands) ; effets des pièges et des lectures dangereuses (dégâts, sauvegarde, condition) ; affichage des aides de jeu.
  - Décisions du 2026-12-17 : trois PR (L4.1 dés, repos long et bourse ; L4.2 jets de sauvegarde et dégâts hors combat ; L4.3 aides de jeu). Un choix trop cher est grisé avec son prix ; à 0 PV hors combat, un personnage est stabilisé à 1 PV, et le groupe entier à terre perd la partie ; les aides de jeu se relisent à tout moment ; les lieux sont un passage carrefour et des drapeaux, sans écran à part. Pour les gobelins : des pièces sur la bande, et un éboulement sur la crête ratée (L4.2).
  - [x] L4.1 Dés, repos long, bourse (PR #115). Réalisé : les dés du récit sont sauvegardés par l'état du générateur (`Dice.state`, plutôt qu'une graine et un compteur : même effet, sans recompter) ; `LongRest` (une aube passe avec lui : la baguette regagne 1d6+1 charges) ; bourse (`StoryRun.gold`, effets gagner et payer, `ChoiceDef.cost`) affichée dans le récit ; 20 po sur les gobelins vaincus. Sauvegarde toujours en version 7, pas encore publiée.
  - [x] L4.2 Jets de sauvegarde et dégâts hors combat (PR #116). Décisions du 2026-12-17 : après une défaite hors combat, l'écran de défaite propose de reprendre au dernier choix (la dernière sauvegarde, mêmes dés) ; la sauvegarde dont le joueur choisit qui la tente attend Freeport (aucun passage des gobelins n'en a besoin). Réalisé : `SkillCheck` devient `StoryTest` (test de compétence ou jet de sauvegarde) ; effet de passage « jet de sauvegarde » (le groupe ou un personnage nommé, dégâts lancés une fois pour tous ceux qui ratent) ; 0 PV hors combat, stabilisé à 1 PV, tout le groupe à terre perd la partie ; éboulement sur la crête ratée.
  - [x] L4.3 Aides de jeu (PR #117). Décisions du 2026-12-18 : une aide de jeu trouvée s'ouvre d'office après les répliques ; pour les gobelins, le registre de la caravane, trouvé avec la baguette. Réalisé : `HandoutDef` (un fichier par aide, dans `handouts/` de la campagne), effet « aide de jeu donnée », `StoryRun.handouts` sauvegardé ; `HandoutsPanel`, ouvert d'office, par le bouton Documents (D) du récit ou par le menu pause, en combat aussi (D y frappe à mains nues).
- [x] **Outils** (PR #118). `scripts/scenario_runner.gd` pilote aussi la scène de récit ; `Autoplay` reçoit une règle pour les choix (premier choix libre, meilleur personnage).
  - Décision du 2026-12-18 : la démo garde le premier choix seul (un chemin, des journaux de référence stables) ; les autres chemins se jouent au banc de scénarios. Réalisé : la règle des choix d'`Autoplay` était déjà là depuis L3 (premier choix que la bourse permet, meilleur personnage, dés de vie dépensés, document trouvé non ouvert) ; le banc part d'un passage (`r.story`), suit les changements d'écran (le combat ouvert par le récit, avec les mêmes dés) et reçoit les commandes du récit ; exemple `scripts/scenarios/exemple_recit.gd`.

### 1.11.0 — Magie et groupe de quatre

Sauvegarde v8 et enregistrement v8, par migration. La liste des sorts suit les prétirés et l'aventure (M0) ; visée : une dizaine au niveau 1.

- [x] **G1 Cœur des sorts** (PR #120). L'effet du sort sort de `rules/actions/magic_action.gd` vers `rules/magic/` ; la baguette garde ses règles d'objet, `CastSpellAction` dépense des emplacements. Les traces de dés de la baguette restent identiques.
  - Décisions du 2026-12-18 : le lanceur est l'Ensorceleur, en avance sur les prétirés (escarmouche seulement) ; Préparer un sort dès G1 ; une page « Sorts » dans le menu de commandes, entre Attaquer et Capacités.
  - Réalisé : `rules/magic/` (`MagicMissile`, partagé par la baguette et l'emplacement) ; `SpellcastingFeature` (sorts préparés, emplacements comptés comme ses utilisations, rendus par le repos long) ; `CastSpellAction` ; composantes verbale (révèle un lanceur caché) et somatique (main libre) ; Préparer un sort ; fiche `sorcerer_lvl1`. Écart au plan : pas de format v8 dans ce jalon, l'enregistrement gagne seulement un type d'action et un champ facultatif, que l'ancien format relit ; v8 vient avec les prétirés (G6).
- [x] **G2 Sorts mineurs et sauvegardes** (PR #121). Jet d'attaque de sort ; jets de sauvegarde des six caractéristiques (`rules/combat/saving_throws.gd` n'accepte que Force et Dextérité). Les trois sorts mineurs de Malevir (Trait de feu, Rayon de givre, Poigne électrique) se jouent comme des attaques d'arme (`SpellDef.as_weapon`) ; la Concentration passe par `SavingThrows`. Décisions du 2026-12-19 : un sort mineur se prépare (Concentration, sans emplacement) ; touches des sorts C, B, Z, M.
- [x] **G3 Zones d'effet** (PR #122). Cône et cube sur la grille (`rules/board/`), conventions consignées dans `docs/rules-deviations.md` ; les sauvegardes d'une zone se jouent dans un ordre fixe et peuvent s'interrompre (Chance du Halfelin). Décisions du 2026-12-19 : Mains brûlantes et Vague tonnante ; la sphère vient avec Sommeil (G7) ; règle de la demi-case ; Malevir prépare ses trois sorts de niveau 1 jusqu'aux prétirés ; pas de Préparer pour un sort de zone.
- [x] **G4 Soins et action bonus** (PR #123). Sorts de soin ; règle d'un seul emplacement par tour. Décisions du 2026-12-20, prises seul : Clerc de niveau 1 en avance (escarmouche, tableau standard, cotte de mailles et fléau), Épargner les mourants, Soins et Mot de guérison ; sorts et caractéristique d'incantation sur la fiche ; un sort de soins vise toute créature en vue, soi compris, les anneaux seulement les alliés blessés ; pas de Préparer pour un sort de soins.
- [x] **G5 Sort de réaction** (PR #124). Bouclier, par une fenêtre de décision comme les autres ; la CA devient une question posée à l'état du combat. Décisions du 2026-12-20, prises seul : Malevir prépare Bouclier en plus (écart levé en G6) ; Bouclier proposé sur une touche seulement (le déclencheur Projectile magique attend un ennemi qui le lance) ; « Décider pour moi » le lance s'il fait rater l'attaque.
- [ ] **G6 Les quatre prétirés et les monstres.** Quatre fiches de niveau 1 : Clerc nain, Guerrier gnome, Roublarde humaine, Ensorceleur elfe, avec les espèces et les historiques du SRD ; monstres de la partie I ; l'IA apprend à lancer un sort (le mode démo joue les personnages) ; des monstres qui frappent pour assommer, et une rencontre qui dit quand l'ennemi fuit.
  - Découpage et décisions du 2026-12-20, prises seul : cinq PR.
    - [x] **G6.1 Prétirés** (PR #125). Les quatre fiches remplacent l'Ensorceleur et le Clerc provisoires (l'écart des sorts préparés de Malevir disparaît : Projectile magique et Mains brûlantes, Bouclier par Magic Initiate). Historiques : Acolyte (Thorgrim), Soldat (Rollo), Criminelle (Alaina), Sage (Malevir) ; Malevir haut-elfe. Règles ajoutées : Magic Initiate (un lancer sans emplacement par repos long), Polyvalente, Two-Weapon Fighting, Nick, Ruse gnome. Les sorts sans effet sur le plateau ne sont pas sur les fiches ; Vision dans le noir, Stonecunning, Trance sans effet ; Dwarven Resilience et Fey Ancestry attendent G7. Formats inchangés : les prétirés n'entrent dans l'histoire qu'en F1, v8 vient quand un format change vraiment.
    - [x] **G6.2 Sorts de Thorgrim** (PR #126). Flamme sacrée (sauvegarde d'une créature visée, sans abri, rien sur une réussite) et Éclair traçant (effet « Éclairé » : la prochaine attaque de n'importe qui a l'avantage). Décidé le 2026-12-20 : Flamme sacrée ne se prépare pas.
    - [x] **G6.3 Sorcellerie innée** (Malevir, PR #127) : action bonus, deux fois par repos long, une minute : +1 au DD de ses sorts, avantage à ses attaques de sort. Séparée de G6.2 le 2026-12-20 : la minute (10 rounds) a demandé une durée en rounds (`Effect.Expiry.ROUND_REACHED`). Décidé seul : elle vaut pour tous ses sorts.
    - [ ] **G6.4 Monstres de la partie I.** Des monstres qui frappent pour assommer, et une rencontre qui dit quand l'ennemi fuit.
    - [ ] **G6.5 L'IA lance des sorts.** Le mode démo joue les quatre prétirés ; un ennemi lanceur de sorts, s'il y en a un dans la partie I.
- [ ] **G7 Ce que demande l'aventure, en règles du SRD.** Concentration généralisée (Bénédiction ; Sommeil attend le niveau 2 de Malevir, qui préparera quatre sorts, en F2) ; conditions Empoisonné, Charmé, Effrayé ; résistances, vulnérabilités, immunités ; boucliers (l'écart consigné disparaît) ; potion et objets +1. Chacune pour elle-même, testée sans l'aventure.

### 2.0.0 — Mort à Freeport

- [ ] **F1 Parties I et II** (niveau 1). Passages, rencontres, cartes, illustrations, dans `data/campaigns/freeport/` et sans toucher aux règles ; licences (`LICENSES/`, écran Crédits, README). Toute règle qui manque est relevée, puis ajoutée à part, comme une règle du SRD.
- [ ] **F2 Niveau 2 et partie III.** Montée de niveau par étape, après les Boucliers jaunes : changement de fiche (une fiche par niveau et par prétiré, pas de constructeur de personnage, pas de compteur d'expérience) ; capacités de niveau 2 des quatre classes ; contenu de la partie III. Le niveau 3 (sous-classes, sorts de niveau 2) part avec *Terreur à Freeport*.
- [ ] **F3 Équilibrage et clôture.** Rencontres réglées avec `CombatSimulator` ; partie complète jouée par le commanditaire ; version.

## Hors de la 2.0

Création libre de personnages, inventaire complet et marchands (au-delà de ce que l'aventure exige), niveaux de difficulté, anglais, niveau 3 et sous-classes, attaques multiples des monstres (le navire orque reste du récit).

## Ce qu'on coupe d'abord

Si une version s'allonge, dans cet ordre : les palettes (E7), une image de carte par rencontre, un écran des lieux séparé (un passage en liste suffit), le nombre de sorts, le nombre de passages.

## Risques

- Volume de la 2.0 : trois parties, douze fiches, des dizaines de passages. Chaque partie est un jalon jouable ; on peut publier après la partie I.
- Sens des couleurs perdu en noir et blanc : un audit, couleur par couleur, en E6.
- Journaux de démo : la comparaison ligne à ligne cesse d'être possible quand l'histoire bifurque (1.10.0) ; les escarmouches de référence et le parcours automatique prennent le relais.
- Ordre des dés dans les zones d'effet et les sorts de réaction : traces de dés vérifiées à chaque jalon de la 1.11.0.
- Sources des images : chaque image entre avec sa licence dans `assets/CREDITS.md`, vérifiée par le test existant.
- Écriture : l'aventure donne la trame et le texte, mais les choix et les tests d'un livre-jeu sont à construire ; le ressenti reste au commanditaire, passage par passage.

## Fichiers critiques

- Récit : `autoload/game_state.gd`, `autoload/save_manager.gd`, `rules/story/story_run.gd`, `data/defs/passage_def.gd`, `scenes/story/story_screen.gd`, `rules/party/party_member.gd`.
- Tests d20 : `rules/combat/d20_test.gd`, `rules/combat/d20_tests.gd`.
- Magie : `rules/actions/magic_action.gd`, `data/defs/spell_def.gd`, `rules/combat/saving_throws.gd`, `rules/ai/enemy_ai.gd`.
- Écran de combat : `scenes/combat/combat.tscn`, `event_player.gd`, `board_view.gd`, `combat_hud.gd`, `ui/theme.tres`.
- Outils : `scripts/scenario_runner.gd`, `autoload/autoplay.gd`, `tests/data/story_test.gd`, `tests/architecture_test.gd`.

## Sources

- Death in Freeport, édition True20, sur l'index officiel de Green Ronin : https://freeronin.com/gr_files/DeathInFreeportTrue20.pdf
- Politique de contenu de fans de Wizards of the Coast : https://company.wizards.com/en/legal/fancontentpolicy
- SRD 5.2.1 : https://www.dndbeyond.com/srd
- Résolutions multiples, documentation de Godot : https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
- Cartes de Dyson Logos sous licence d'usage libre : https://dysonlogos.blog/maps/commercial-maps/
- Polices Press Start 2P et Silkscreen (OFL) : https://fonts.google.com/specimen/Press+Start+2P, https://fonts.google.com/specimen/Silkscreen
- Pictogrammes game-icons.net (CC BY 3.0) : https://game-icons.net/about.html
- Jet de dé de Baldur's Gate 3 : https://bg3.wiki/wiki/Dice_roll
