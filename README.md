# Projet Phénix

[![Tests](https://github.com/jonathan-sousa/tactical-srd/actions/workflows/tests.yml/badge.svg)](https://github.com/jonathan-sousa/tactical-srd/actions/workflows/tests.yml)

Mini jeu tactique au tour par tour pour PC, en 2D vue de dessus sur grille, basé sur les règles publiées dans le SRD 5.2.1. « Projet Phénix » est un titre provisoire.

Le jeu enchaîne un écran titre, un menu et une histoire en livre-jeu (des passages, des choix, des tests de compétence) avec ses combats, puis une fin, avec options et sauvegarde. Nouvelle partie propose deux histoires.

La première, « La route de Pierrefeu », est courte. Le joueur commande un groupe de deux personnages de niveau 1, un Guerrier et Tobin, un Roublard halfelin. Ils tombent d'abord dans l'embuscade d'un gobelin, prennent un repos court, peuvent fouiller les caisses de la caravane (une baguette, un registre), puis montent tout droit ou longent la crête pour affronter une bande (un gobelin guerrier et deux sbires) retranchée derrière des palissades.

La seconde, « Le bibliothécaire disparu », adapte une aventure publiée sous Open Game License (voir « Licence et attribution ») : quatre héros de niveau 1, Thorgrim, Rollo, Alaina et Malevir, débarquent sans le sou dans la cité marchande de Freeport. Sur les quais, la presse les attaque : une bande de racoleurs qui les assomme pour les vendre comme équipage, et qui fuit dès que trois des siens sont tombés. Battus, ils se réveillent dans la cale d'un navire. Vient ensuite l'offre de frère Egil, inquiet pour son ami Lucius, avec ses réponses, puis la Plume du Lettré, une auberge où écouter les rumeurs et se reposer. L'enquête mène, dans l'ordre qu'on veut, à la maison de Lucius (des tests d'Investigation y trouvent sa liste et son journal), au *Bloody Vengeance*, un navire pirate orque qu'on épie, qu'on visite en douce ou dont on soudoie le capitaine, et au temple du dieu du Savoir, où Milos, l'assistant du grand prêtre, répond aux questions mais ne laisse passer personne. Au coucher du soleil, les Boucliers jaunes, des mercenaires payés pour faire taire les curieux, leur tendent une embuscade, et fuient dès que leur chef tombe. La nuit suivante, les quatre héros passent au niveau 2. Au matin, deux pistes mènent à la maison murée où se cache la secte : Enzo, qui attend au Goéland noir une paie qui ne viendra pas, ou Milos, qu'on file à travers le marché. On crochète la porte ou on l'enfonce, puis, dans la cave, un tonneau cache un escalier. Il descend à un carrefour où guettent une fosse et les hommes-serpents dégénérés, plus nombreux et en embuscade si le groupe a fait du bruit en chemin. Du carrefour, une porte ouvre sur la salle d'initiation de la secte, avec ses chandeliers d'argent et un gong qu'il vaut mieux ne pas frapper, une autre sur un couloir et le trésor, gardé par quatre squelettes : de l'or, un bouclier et une lance magiques, une potion. Une troisième porte ouvre sur la bibliothèque de Milos, son livre interdit et une lettre qui annonce la suite. Au bout du couloir, le temple de l'Innommable : Milos et ses deux servants y attendent les héros. Vaincu, Milos se révèle homme-serpent ; derrière l'autel, Lucius, ligoté, attend des soins, puis raconte ce qu'il a subi, et Egil paie ce qu'il doit. L'histoire finit là, ouverte sur la suite.

Le sprint 2 a peaufiné le combat 1v1 du départ (règles complètes du Guerrier et du Gobelin, prévisions, graphismes, son, export Windows). Le sprint 3 « Escouade » a ajouté le groupe, le Roublard, la bande, l'abri partiel et l'action Aider. Le sprint 4 « Lisibilité » a rendu le combat lisible : bulles au survol, fiche des combattants, vue tactique, panneau d'actions par coût, et le terrain difficile. Le sprint 5 « Zéro écart » a rapproché le jeu du SRD : choix du joueur, armes en main et au sol, frappe à mains nues (Agripper, Pousser), jets de sauvegarde, action Préparer. Le sprint 6 « Clarté » a rangé l'interface : une barre de commandes en bas avec des icônes, les actions en trois niveaux (courantes, de situation, dans un volet), une barre d'initiative avec les PV, le bandeau du dernier jet, Préparer dans la barre et une aide qui ne parle que quand c'est utile. La version 1.7 a couvert les derniers écarts au SRD (la 1.7.1 y ajoute la préparation d'un sort, avec la Concentration, et une vitesse des combats réglable : Lente, Normale, Rapide ou Pas à pas ; la 1.7.2 range et outille le code sans changer le jeu) : ramasser n'importe quelle arme (maîtrise, Finesse, Lourde), aider un allié à un test, étudier un monstre pour connaître sa fiche, influencer un gobelin pour qu'il fuie ou se rende, et l'action Magie avec une Baguette de projectiles magiques. La version 1.8 fait du contenu des fiches qu'on ajoute sans toucher au moteur (objets, armures, sort, capacités) et donne au code des noms homogènes ; les 1.8.1 à 1.8.4 corrigent ce qu'une revue complète a trouvé : sécurité, écarts au SRD, interface, puis tests et dette ; la 1.8.5 range le code pour que chaque responsabilité soit à sa place, sans changer le jeu, et la 1.8.6 fait quitter le jeu proprement, sans son retenu à la fermeture. La 1.9.0 change le visage du jeu sans toucher aux règles : un rendu à l'encre en deux tons (cinq palettes au choix), du pixel art, un écran de combat en deux colonnes, une carte de jet, des tours lisibles et un glossaire au survol. La 1.10.0 fait de l'histoire un livre-jeu : des choix, des tests de compétence, des dangers, une bourse, un repos long et des documents à relire. La 1.11.0 apporte la magie et le groupe de quatre : les prétirés de l'aventure à venir, leurs sorts, leurs boucliers et leurs potions, en escarmouche. La 1.12.0 ouvre la seconde histoire, à Freeport : ses parties I et II, de l'arrivée sur les quais à l'embuscade des Boucliers jaunes. La 1.13.0 la mène à son terme : le niveau 2 des quatre héros, puis la partie III, des souterrains de la secte au temple de l'Innommable et à la délivrance de Lucius. La 1.13.1 corrige deux combats qui pouvaient rester bloqués et règle la difficulté des Boucliers jaunes et du temple. La 1.14.0 rend au jeu ses couleurs, par défaut : les dessins des premières versions, un décor par rencontre et une interface aux cadres d'or brun ; les palettes en deux tons restent au choix. La 1.15.0 ouvre le jeu aux agents bêta-testeurs (le pont `--qa`) et donne au joueur F9, qui enregistre un paquet de bug ; elle corrige ce qu'a trouvé le premier, dont un écran débordé à 1280 × 720 dans les combats nombreux. La 1.15.1 corrige ce qu'a trouvé le deuxième, l'agent casseur.

## Aperçu

![Tour du Roublard, arc choisi : la bulle sur le gobelin guerrier donne son état, les chances de toucher, les dégâts et les gestes pour prendre l'arc ; la ligne de tir passe par une palissade marquée d'un bouclier +2.](docs/screenshots/combat-prevision.png)

*Viser : la bulle donne l'état de la cible, les chances de toucher et les dégâts. La ligne de tir traverse une palissade, marquée d'un bouclier « +2 » : l'abri partiel est compté. L'arc n'est pas en main : la bulle dit les gestes de l'attaque (sortir l'arc, ranger l'épée).*

![Survol du bouton Se cacher : les cases hors de vue de tous les ennemis sont en violet, les ennemis qui voient le Roublard sont entourés, et la bulle explique pourquoi il ne peut pas se cacher ici.](docs/screenshots/combat-actions.png)

*La barre de commandes, en bas : l'arme choisie, les actions courantes avec leur icône et leur touche, Magie quand on porte la baguette, le volet « Plus… » et Fin de tour. Survoler une action la montre sur le plateau (ici, les cases d'où se cacher et les ennemis qui voient Tobin) ; sa bulle s'ouvre sur le panneau de droite pour laisser le plateau libre. En haut, l'ordre d'initiative avec les PV ; à droite, le bandeau du dernier jet au-dessus du journal.*

![Vue tactique : arbres barrés, palissades +2, broussailles x2, zones de menace hachurées en rouge, nom et état au-dessus de chaque pion.](docs/screenshots/combat-tactique.png)

*Alt maintenu : la vue tactique montre ce qui bloque, ce qui abrite, ce qui ralentit, et où un ennemi frapperait au passage.*

![Fiche du gobelin guerrier, une fois étudié : PV, CA, vitesse, initiative, attaques, compétences et traits expliqués.](docs/screenshots/combat-fiche.png)

*Clic droit sur un pion : sa fiche, effets, compétences et traits expliqués. Un monstre ne montre ses PV, ses attaques et ses capacités qu'une fois étudié (action Étudier) ; avant, seulement son état, sa CA et ses armes.*

![Préparer dans la barre de commandes : attaquer à l'arc, se déplacer, ou une autre action, chacune avec son icône et sa touche ; la question s'affiche juste au-dessus.](docs/screenshots/combat-preparer.png)

*Préparer : la barre de commandes propose la réponse, puis ce qui la déclenche (un ennemi arrive au contact, entre à portée, apparaît), sans rien poser sur le plateau. Le moment venu, le jeu demande si l'on réagit.*

![Dialogue : Tobin, le Roublard halfelin, relève des traces de pas.](docs/screenshots/dialogue.png)

*Les dialogues de l'histoire, avec le portrait de chaque personnage.*

## Règles implémentées

Source : SRD 5.2.1. Chaque simplification est consignée, avec la règle officielle en regard, dans `docs/rules-deviations.md`, à côté des décisions de MJ (ce que le SRD laisse au meneur de jeu ou ne définit pas sur une grille). `docs/srd-tests.md` donne, pour chaque règle, les tests qui la vérifient.

- **Tour de combat** : déplacement case par case, action, action bonus, réaction ; Foncer, Se désengager, Esquiver, Chercher, Se relever, Se cacher, Aider.
- **Déplacement** : grille à 8 directions, une diagonale coûte une case, pas de coin coupé le long d'un arbre ou d'un muret ; terrain difficile (broussailles) à deux cases ; à terre, on rampe (deux cases, trois en terrain difficile) ou on se relève ; on traverse la case d'un allié, ou celle d'un ennemi neutralisé en terrain difficile, sans pouvoir s'y arrêter.
- **Groupe** : chaque personnage joue à son tour d'initiative ; le combat continue tant qu'un personnage n'est ni mort ni stabilisé.
- **Mains et objets** : chacun tient ses armes en main (deux mains ; il faut les deux pour attaquer avec une arme à Deux mains ou un arc). Changer d'arme se fait pendant l'attaque (une arme sortie ou rangée) et avec l'interaction gratuite du tour (bouton Interagir) ; une deuxième interaction prend l'action Utiliser. Une arme lancée reste au sol sur la case visée, et se ramasse dans sa case ou une case voisine. N'importe qui ramasse n'importe quelle arme : sans la maîtrise de cette arme, pas de bonus de maîtrise au toucher, et sa propriété de maîtrise (Nick, Graze…) ne joue que si elle est sur la fiche ; une arme Lourde donne le désavantage sous 13 de Force. Une arme trouvée sur le champ de bataille est gardée pour les combats suivants. Un personnage inconscient lâche ce qu'il tient.
- **Mains nues** : toute créature peut frapper à mains nues (1 + Force dégâts contondants), agripper ou pousser, pendant l'action Attaque ou en attaque d'opportunité. Agripper et Pousser demandent un jet de sauvegarde de Force ou de Dextérité à la cible (DD 8 + Force + maîtrise). Agrippée, elle a une vitesse de 0 et le désavantage contre les autres ; l'agrippeur la traîne (chaque case coûte 1 de plus) et lâche prise quand il veut ; elle se libère par une action (Athlétisme ou Acrobaties). Pousser la repousse d'une case ou la met à terre, au choix. Les gobelins ne s'en servent jamais : ils cherchent à tuer.
- **Préparer** : on dépense son action pour réagir plus tard, avant son prochain tour. On choisit la réponse (attaquer avec l'arme choisie, se déplacer, ou une action de la barre) et le déclencheur (un ennemi arrive au contact, entre à portée, ou apparaît). Quand il se produit, le jeu demande si l'on réagit ; pour un déplacement, on clique la case d'arrivée.
- **Compétences** : le Guerrier maîtrise Athlétisme et Intimidation (Soldat), Perception et Persuasion (classe), Médecine (Skillful de l'Humain) et, avec le don Skilled (Versatile), Discrétion, Acrobaties et Intuition. Le Roublard maîtrise Escamotage et Discrétion (Criminel), Perception, Acrobaties, Persuasion et Tromperie (classe). La fiche (clic droit) liste les compétences.
- **Jets de sauvegarde** : maîtrises de classe (Force et Constitution pour le Guerrier, Dextérité et Intelligence pour le Roublard), avantage en Dextérité en esquivant, échec d'office en Force et en Dextérité pour un inconscient. Esquiver ne sert plus à vitesse 0.
- **Armure** : la CA vient de l'armure portée (cotte de mailles 16 pour le Guerrier, armure de cuir 11 + Dextérité, soit 14, pour le Roublard) ; la cotte de mailles donne le désavantage en Discrétion. Les monstres gardent la CA de leur bloc de statistiques.
- **Attaques** : au corps à corps, à distance et lancées, portées normale et longue, désavantage avec un ennemi au contact, ligne de vue (un obstacle est un abri total), abri partiel (+2 CA derrière un muret ou une autre créature), avantage et désavantage qui s'annulent, coups critiques, attaques d'opportunité (le joueur est consulté à chaque fois).
- **Guerrier humain niveau 1, historique Soldat** : Great Weapon Fighting, Second Wind, Weapon Mastery (épée à deux mains : Graze, fléau : Sap, javelots : Slow), Savage Attacker, Inspiration héroïque.
- **Roublard halfelin niveau 1, historique Criminel** : Attaque sournoise (1d6), Expertise (Discrétion, Perception), Weapon Mastery (épée courte et arc court : Vex), combat à deux armes, Chance et Discrétion naturelle du Halfelin, don Alert (échange d'initiative), flèches comptées (la moitié se récupère après le combat).
- **Gobelin guerrier** : cimeterre et arc court, +1d4 dégâts avec l'avantage, Nimble Escape (se désengager ou se cacher par une action bonus).
- **Sbire gobelin** : trois dagues, au corps à corps ou lancées (il ramasse celles qui sont à portée de main), Nimble Escape.
- **Aider** : distraire un ennemi au contact (avantage à la prochaine attaque d'un allié), stabiliser un allié mourant (Sagesse (Médecine) DD 10), ou aider un allié en vue à un test : on choisit une compétence que l'on maîtrise, et son prochain test avec elle a l'avantage, jusqu'à notre prochain tour.
- **Repos court** entre les deux combats : chaque personnage blessé dépense son dé de vie s'il le veut (une question), et Second Wind récupère une utilisation. Un passage du récit peut aussi donner un **repos long** : tout revient, et la baguette se recharge à l'aube.
- **Dangers** dans le récit : jets de sauvegarde de tout le groupe ou d'un personnage, dégâts pour ceux qui ratent (l'éboulement de la crête). Hors combat, un personnage à 0 PV se relève à 1 PV ; si tout le groupe tombe, on reprend au dernier choix.
- **Documents** trouvés en route (le registre de la caravane) : ils s'ouvrent à la découverte, puis se relisent à tout moment, par le bouton Documents (**D**) du récit ou par le menu pause.
- **Bourse** du groupe, en pièces d'or : un passage en fait gagner ou payer, un choix peut coûter des pièces (grisé tant que la bourse ne suffit pas).
- **Choix du joueur** : Chance du Halfelin, Savage Attacker (le jet gardé), Inspiration héroïque sur n'importe quel d20 ou dé de dégâts, arme de l'attaque d'opportunité (ou mains nues, Agripper, Pousser), Bouclier quand une attaque touche, repousser ou mettre à terre, ordre des personnages à égalité d'initiative. Le jeu pose la question ; un seul réglage des Options, « Choix pendant les jets », le laisse décider pour tous les personnages (relancer le 1, garder le meilleur jet, frapper l'ennemi qui s'éloigne, relancer un échec grâce à l'Inspiration, lancer Bouclier s'il fait rater l'attaque).
- **Étudier** : test d'Intelligence (Arcanes, les gobelins étant des Fées) DD 10 sur un ennemi en vue. Réussi, ce type de monstre est connu pour toute la partie (sauvegardé) : ses PV exacts, ses attaques et ses capacités s'affichent ; avant, sa fiche ne montre que son état, sa CA et ses armes.
- **Magie** : après l'embuscade, le Roublard trouve une Baguette de projectiles magiques (7 charges). Tenue en main, elle lance Projectile magique avec l'action Magie : 1 à 3 charges, 3 à 5 fléchettes de 1d4 + 1 dégâts de force qui touchent toujours, à répartir d'un clic par fléchette entre les créatures en vue. La dernière charge peut la réduire en poussière (1 sur un d20). Préparée (action Préparer), la magie part tout de suite et se garde par Concentration jusqu'au prochain tour : des dégâts demandent une sauvegarde de Constitution, et tomber inconscient la brise.
- **Influencer** : pousser un gobelin en sang, ou le dernier debout, à fuir (Intimidation) ou à se rendre (Persuasion) : Charisme DD 15 avec le désavantage (il est hostile). Réussi, il quitte le combat ; raté, la même façon ne marche plus sur lui pendant ce combat.
- **Se cacher et chercher** : condition Invisible, attaque à l'aveugle d'une case, embuscade et surprise au début du combat. Un caché est trouvé par l'action Chercher, s'il finit son tour en vue d'un ennemi, si un ennemi finit son déplacement en vue de lui, par une Perception passive suffisante ou si on le heurte (règles de MJ, voir `docs/rules-deviations.md`).
- **0 PV** : mort du monstre, personnage inconscient et à terre, jets contre la mort, dégâts massifs, critique automatique au contact. Option « Assommer » dans le volet Attaque (touche **X**) : active, une attaque au corps à corps assomme au lieu de tuer (1 PV, inconscient) ; le bouton Attaque le rappelle. Plus d'ennemi debout mais un compagnon mourant : le combat continue le temps de le stabiliser ; un stabilisé reprend connaissance au bout de 1d4 heures. La mort d'un compagnon met fin à l'aventure.
- **Espace partagé** : arrêté de force dans la case d'un allié (heurt d'un caché, mise à terre), on y reste ; finir son tour dans l'espace d'une autre créature fait tomber à terre, sauf si l'on est plus grand qu'elle.
- **IA** : une action à la fois ; elle se cache, tire de loin, se désengage avant de reculer à l'abri, vise le personnage debout le plus proche en chemin et n'achève un personnage à terre que faute de mieux.

## Prérequis

- [Godot 4.7.2 stable](https://godotengine.org/download/archive/), version standard (pas .NET).
- [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3, déjà inclus dans `addons/gdUnit4`.
- Pour le lint seulement : gdtoolkit 4.5.0, installé par [mise](https://mise.jdx.dev) d'après `mise.toml` (`mise install`), ou à la main (`pip install "gdtoolkit==4.5.0"`).
- Pour la couverture seulement : uv 0.13.12, installé par mise (`mise.toml`), qui lance [hqf-godot-coverage](https://github.com/olivierpons/hqf-godot-coverage) sans rien installer dans le projet.

## Ouvrir le projet

1. Lancer Godot, cliquer sur **Importer**, choisir le `project.godot` à la racine du dépôt.
2. À la première ouverture, Godot importe les ressources dans `.godot/` (ignoré par Git).
3. Le plugin gdUnit4 est activé dans le projet : l'onglet **GdUnit** apparaît dans l'éditeur.

## Lancer le jeu

- Depuis l'éditeur : touche **F5**. Écran titre, menu, intro, combat, puis outro (ou écran de défaite). **Échap** ouvre le menu pause pendant le récit et le combat. Dans le récit, **Tab** passe les répliques, **H** ouvre l'historique, **D** les documents trouvés et les touches **1** à **9** choisissent.
- Combat seul : ouvrir `scenes/combat/combat.tscn` puis touche **F6**.

Commandes du combat :

- clic sur une case tramée (atteignable) : se déplacer ; le coût du trajet s'affiche sur la case d'arrivée, et le chemin passe en croix s'il provoque une attaque d'opportunité, les cases menacées cerclées de dents de scie ;
- clic sur un ennemi : l'attaquer avec l'arme choisie. Après une attaque avec une arme Légère, un nouveau clic fait l'attaque de la main libre (action bonus) ;
- clic sur un allié mourant au contact : le stabiliser (action Aider) ;
- clic sur un ennemi caché (pion transparent), ou **Maj** + clic sur une case : attaque à l'aveugle ;
- menu de commandes, à gauche sous la fiche : **Attaquer** (l'arme choisie à droite ; sa page : les armes, puis Frapper, Agripper et Pousser à mains nues, et l'option Assommer), **Capacités** (Second souffle du Guerrier ; la ligne disparaît quand il n'y a rien), **Actions** (celles de la situation en tête, seulement quand elles servent, puis Foncer, Se désengager, Esquiver, Se cacher, Préparer, Aider, Étudier, Influencer, Interagir) et **Fin de tour**. Une page s'ouvre à la place du menu ; Échap ou sa ligne de retour y ramène ;
- **Préparer** : le menu propose les réponses (touches **1** à **9**), puis les déclencheurs ; la question s'affiche à droite du plateau. **Échap** revient à l'étape d'avant, ou renonce ;
- chaque action garde sa touche, quel que soit le personnage, page ouverte ou non, rappelée à droite de sa ligne : **1** Foncer, **2** Se désengager, **3** Esquiver, **4** Se cacher, **5** Chercher, **6** Aider, **7** Second souffle (Guerrier), **8** Se relever, **9** Préparer, **0** Se libérer, **F** Lâcher prise, **X** Assommer (position de la touche, comme les armes) ;
- trois premières lettres de la rangée du haut (**A Z E** en AZERTY) : choisir une arme du personnage commandé, page ouverte ou non ;
- trois premières lettres de la rangée du milieu (**Q S D** en AZERTY) : mains nues, Agripper, Pousser ; puis clic sur l'ennemi ;
- **C**, **B**, **Z**, **M**, puis **K** et **L** (positions physiques) : les sorts de la page Sorts, dans l'ordre ; puis clic sur la cible, ou, pour un sort de zone, une direction (la case pointée) et un clic ;
- **R** : Ramasser une arme à portée de main quand il y en a une, sinon Interagir (sortir ou ranger une arme ; une question s'il y a plusieurs gestes possibles) ;
- **O** / **N** : répondre à une question (relance, Chance, Bouclier, échange d'initiative d'Alert) ; **1**, **2**… quand il y a plusieurs réponses (attaque d'opportunité : une arme, mains nues, Agripper ou Pousser ; repousser ou mettre à terre ; jet gardé de Savage Attacker ; qui joue en premier), **N** pour ne pas réagir ;
- **Espace** : finir le tour ;
- clic droit sur un pion : sa fiche (Échap, clic ou clic droit la ferme) ;
- **Alt** maintenu : la vue tactique ;
- **Échap** : le menu Pause, dont la page **Commandes** rappelle tous ces gestes et ces touches.
- En ligne de commande : `godot --path .`

Ce que montre l'interface :

- **Bulle au survol** : sur un ennemi, son état, sa CA, ses effets, la distance, puis la prévision avec l'arme choisie (chances de toucher, dégâts, abri, avantage ou désavantage et leur raison, Attaque sournoise) ; sur un allié, ses PV et ses jets contre la mort ; sur un arbre, une palissade ou des broussailles, leur règle ; sur une case où une arme est tombée, laquelle. Rien sur une case d'herbe libre. Avant une attaque, la bulle dit aussi les gestes qu'elle demande (« sort arc court (pendant l'attaque), range épée courte (interaction gratuite) »). Avec Agripper ou Pousser, elle donne la chance que la cible rate sa sauvegarde.
- **Armes au sol** : dessinées dans le coin de leur case. La fiche du personnage dit ce qu'il a en main, et la bulle d'une arme où elle se trouve (en main, rangée, au sol).
- **PV des ennemis** : leur état seulement (Indemne, Blessé, En sang à la moitié de leurs PV ou moins, comme « Bloodied » dans le SRD), tant que ce type de monstre n'a pas été étudié.
- **Bandeau de tour**, en haut du plateau : à qui c'est le tour, précédé de l'anneau de son camp (lisse pour un allié, dentelé pour un ennemi, comme sous les pions) ; pendant le tour d'un ennemi, ce qu'il va faire avant qu'il le fasse, sa cible ou sa destination entourée d'un double anneau. Le pion qui joue a un anneau plus épais et une onde à ses pieds. En vitesse « Pas à pas » (Options), chaque action ennemie attend un clic ou Espace.
- **Barre d'initiative**, en haut de l'écran : le round, puis une pastille par combattant dans l'ordre du tour (sprite, nom, score d'initiative, barre de PV et état : PV exacts des héros, état des ennemis, Caché, Mort ; un mourant montre ses jets contre la mort : une case pleine par réussite, une case barrée par échec). Sous le sprite, l'anneau du camp ; cadre plein pour le combattant qui joue, tramé pour les autres. Au survol, son pion s'illumine et une bulle dit qui il est ; clic droit : sa fiche.
- **Plateau au centre**, et à sa droite la **carte de jet** : le dernier jet du combat, le vôtre ou celui d'un ennemi. La difficulté en grand (CA ou DD) et ce qu'elle désigne, le d20 qui roule (deux dés pour l'avantage, celui qu'on écarte grisé), chaque part du bonus (caractéristique, maîtrise, expertise), le total et un tampon (Touché, Raté, Critique, Réussi, Échec), vert s'il vous arrange, rouge sinon, or pour un critique en votre faveur ; dessous, les dégâts. Un clic passe l'animation.
- **À droite du plateau**, sous la carte de jet, la narration (ce qui vient de se passer) ; une aide du moment (un refus, une cible à choisir) prend sa place, puis la rend.
- **Fiche du personnage commandé**, en haut de la colonne de gauche : PV et CA, budget du tour (une case par coût, A action, B action bonus, R réaction, tramée une fois dépensée) et jauge de déplacement, ressources, ce qu'il a en main, effets.
- **Journal** : un tiroir, fermé par défaut, qu'ouvrent le bouton Journal en haut à droite ou la touche J.
- **Menu de commandes** : chaque ligne montre son icône, son nom, sa touche et la case de son coût (A, B, R, la même que sur la fiche), tramée quand ce coût est dépensé ; une ligne impossible a un cadre en pointillé. Au survol, une bulle courte dans la colonne de droite (coût, effet en une phrase, raison d'un refus), pour laisser le plateau libre, et un aperçu sur le plateau (portée de Foncer, menaces que Se désengager évite, cases d'où se cacher, ennemis qui vous voient, cibles d'Aider). Une question (réaction, jet à garder) prend la place du menu, une réponse par ligne.
- **Ligne d'aide**, à droite du plateau : seulement ce qui sert sur le moment (la question en cours, un mode comme Aider, le tour adverse, la légende de la vue tactique). Un refus s'y affiche précédé de « ▼ » et s'efface au bout de trois secondes. Le rappel des gestes n'y figure que pendant le premier round ; ensuite, sans aide, la ligne raconte ce qui vient de se passer.
- **Glossaire au survol** : les mots des règles sont soulignés (fiche, bulles du menu, carte de jet, narration, aide, questions, journal, fiche d'un pion). Survolé un instant, un mot ouvre sa définition dans une bulle ; les mots soulignés de la bulle ouvrent la suivante, à côté, comme dans Baldur's Gate 3. Les cases A, B, R et le déplacement ouvrent la leur. La chaîne se referme quand la souris s'en va.
- **Curseur** : une main si le clic fait quelque chose, un sens interdit s'il serait refusé.

## Mode démo

Le jeu peut se jouer tout seul, de l'écran titre à la fin de l'histoire, puis se fermer :

```sh
godot --path . -- --autoplay --seed=42 --speed=2
```

- `--seed=N` : graine des dés. Même graine, même code, même partie, à chaque fois.
- `--speed=N` : accélère le jeu (de 0,25 à 16, 1 par défaut).
- `--campaign=id` : l'histoire jouée, `goblins` (par défaut, la première du menu) ou `freeport`.
- Le groupe est conduit par la même IA que les gobelins. Le journal du combat est recopié dans la console (lignes `[démo]`), avec un résumé à la fin.
- Dans le récit, la démo prend le choix qui mène au passage lu le moins récemment (un passage jamais lu d'abord) : elle visite chaque lieu sans tourner en rond.
- La partie du joueur n'est pas touchée : le mode démo sauvegarde dans `user://autoplay_save.json`.
- Sans fenêtre, pour ne lire que le journal : ajouter `--headless` avant `--path`.

Pour reproduire un comportement signalé, il suffit de donner sa graine.

### Escarmouche

Une rencontre peut aussi se lancer directement, hors de l'histoire, avec le groupe voulu (ids des fiches de `data/characters`, séparés par des virgules) :

```sh
godot --path . -- --encounter=goblin_band --party=fighter_lvl1,rogue_lvl1
```

Fiches disponibles : `fighter_lvl1` (Guerrier), `rogue_lvl1` (Roublard), et les quatre prétirés de *Mort à Freeport*, qui ne jouent encore qu'en escarmouche : `thorgrim_lvl1` (Thorgrim, Clerc nain, qui stabilise un mourant et lance Flamme sacrée à volonté, soigne par Soins et Mot de guérison, et frappe par Éclair traçant), `rollo_lvl1` (Rollo, Guerrier gnome, deux marteaux légers et Combat à deux armes), `alaina_lvl1` (Alaina, Roublarde humaine, deux épées courtes et une arbalète légère) et `malevir_lvl1` (Malevir, Ensorceleur elfe, trois sorts mineurs à volonté, Projectile magique et Mains brûlantes avec ses emplacements, Bouclier par sa réaction, et sa Sorcellerie innée). Leurs fiches de niveau 2, `thorgrim_lvl2`, `rollo_lvl2`, `alaina_lvl2` et `malevir_lvl2`, ont plus de PV et, pour les lanceurs de sorts, trois emplacements ; Malevir y prépare aussi Vague tonnante et Sommeil, et Rollo a la Fougue (une action de plus) et l'Esprit tactique (1d10 sur un test raté), Alaina la Ruse (foncer, se désengager ou se cacher par une action bonus), Malevir la Source de magie (2 points de sorcellerie, qui font un emplacement de sort) et la Métamagie (Sort prudent, Sort accéléré), Thorgrim le Conduit divin (l'Étincelle divine, qui soigne un allié ou blesse un ennemi, et le Renvoi des morts-vivants, qui les fait fuir) et Bouclier de la foi (+2 à la CA d'une créature). Par exemple, `--party=thorgrim_lvl1,rollo_lvl1,alaina_lvl1,malevir_lvl1`.

Rencontres disponibles : `goblin_ambush` et `goblin_band` (l'histoire des gobelins), et `press_gang`, la presse de *Mort à Freeport* : sept racoleurs armés de gourdins et leur chef, qui frappent pour assommer et fuient dès que trois d'entre eux sont tombés (par exemple `--encounter=press_gang --party=thorgrim_lvl1,rollo_lvl1,alaina_lvl1,malevir_lvl1`), et `yellow_shields`, les Boucliers jaunes : une embuscade dans une rue, quatre mercenaires, l'adepte Belko et leur chef Rittoro, qui se battent jusqu'à sa chute, puis `serpent_crossroads` et `serpent_ambush`, les hommes-serpents dégénérés du carrefour, trois qui arrivent ou cinq en embuscade, `skeleton_treasury`, quatre squelettes dans le trésor de la secte (le Renvoi des morts-vivants de Thorgrim, au niveau 2, les fait fuir), et `serpent_temple`, le temple de la secte : Milos, qui paralyse un héros par Immobilisation de personne, jette les autres à plat ventre par Injonction et frappe de sa Lame du pacte, et ses deux servants à l'arbalète, à l'abri des piliers.

Le joueur commande alors le groupe. Avec `--autoplay`, l'IA joue les deux camps, sorts compris, et le jeu se ferme à la fin du combat.


En ligne de commande, en mode headless :

```sh
GODOT_BIN=/chemin/vers/godot scripts/test.sh
```

Le script importe le projet, puis exécute toutes les suites de `tests/`. Le code de sortie vaut 0 si tout passe. Les rapports HTML et XML sont écrits dans `reports/` (ignoré par Git).

Pour un seul fichier : `scripts/test.sh -a res://tests/project_settings_test.gd`.

Les mêmes vérifications tournent sur GitHub Actions sur chaque PR et sur `main` (`.github/workflows/tests.yml`) : toute la suite de tests, qui échoue aussi sur un nœud orphelin ou un objet non libéré à la fermeture, un démarrage du jeu qui échoue sur la moindre erreur ou le moindre avertissement, et le lint (`scripts/lint.sh`). Godot y est installé par `.github/actions/setup-godot`, qui vérifie sa somme SHA-512.

Depuis l'éditeur : clic droit sur le dossier `tests/` puis **Run Tests**.

Couverture des lignes de GDScript par la suite :

```sh
GODOT_BIN=/chemin/vers/godot scripts/coverage.sh
```

L'outil copie le projet hors du dépôt (`${TMPDIR:-/tmp}/tactical-srd-coverage` par défaut, ou le dossier donné en argument, qui doit être vide ou absent : le script l'efface à chaque mesure, et refuse d'effacer un dossier qu'il n'a pas créé), y ajoute une sonde par ligne de code (hors `addons/`, `tests/` et `scripts/`), lance la suite sur cette copie, puis écrit un résumé par dossier (`summary.txt`) et une page par fichier (`html/index.html`, lignes non couvertes en rouge). C'est une mesure, sans seuil : la CI la publie en artefact « couverture » (`.github/workflows/coverage.yml`), sans bloquer une PR.

### Combats automatiques et graines

`CombatSimulator` (dans `rules/`) joue un combat entier sans affichage, les deux camps conduits par l'IA. Avec des dés à graine, le combat est déterministe. Quatre familles de tests s'en servent :

- `tests/rules/reference_combats_test.gd` : une graine par comportement à garantir (embuscade et tir caché, Nimble Escape, Second souffle, Inspiration héroïque, Graze, Chercher, relevé sur un 20, stabilisé, mort, victoire). Les comportements sont décrits dans `tests/helpers/combat_scenarios.gd`.
- `tests/rules/invariants_test.gd` : 300 combats, et après chaque action des règles qui ne doivent jamais être violées (PV dans les bornes, une action et une action bonus par tour, une réaction entre deux tours, aucune action refusée à l'IA, combat toujours terminé…).
- `tests/scenes/combat_scene_actions_test.gd` vérifie que la scène en mode démo joue exactement le même combat que le simulateur.
- `tests/rules/dice_trace_test.gd` : des combats complets (embuscade, bande, bande où le Roublard vide la baguette ; graines 42, 7 et 1234) doivent lancer exactement les mêmes dés, dans le même ordre, que dans les traces de référence (`tests/fixtures/dice_traces/`). Un remaniement ne doit jamais les changer.

Si un changement voulu des règles ou de l'IA modifie les combats, retrouver une graine pour chaque comportement et réécrire les traces de dés :

```sh
godot --headless --path . -s scripts/find_seeds.gd -- --max=3000
godot --headless --path . -s scripts/write_dice_traces.gd
```

puis recopier les graines dans `tests/rules/reference_combats_test.gd`.

Pour régler la difficulté des rencontres de Freeport, `scripts/balance.gd` joue chacune `n` fois (IA des deux camps, prétirés du niveau où le récit les y mène), puis la partie III enchaînée sans repos, et affiche victoires, rounds, PV restants, chutes et morts :

```sh
godot --headless --path . -s scripts/balance.gd -- --n=200
```

## Arborescence

```text
autoload/      singletons : SceneRouter, GameState, SaveManager, Settings, AudioManager, Autoplay
rules/         moteur de règles pur (RefCounted, aucun Node)
  actions/     actions du joueur et de l'IA (déplacement, attaque, se cacher…)
  ai/          IA des ennemis et simulateur de combats
  attack/      résolution et prévision des attaques, avantage et désavantage
  board/       grille : chemins, ligne de vue, cases
  combat/      état du combat, combattants, initiative, effets, PV, actions préparées
  decisions/   choix en suspens (réactions, fenêtres de décision)
  dice/        dés, tests d20, caractéristiques, jets de sauvegarde
  events/      événements émis par le moteur, rejoués par la présentation
  features/    capacités : style de combat, dons, traits, capacités de classe
  hands/       objets en main et au sol
  party/       le groupe entre deux combats, repos court et long
  record/      enregistrement des combats
data/
  defs/        scripts des types de Resource (CharacterDef, ItemDef, WeaponDef…)
  characters/  .tres des personnages et monstres
  features/    capacités des fiches (nom, description, utilisations, dés)
  weapons/
  armor/       armures des personnages
  magic_items/ objets magiques (la baguette)
  spells/      sorts (ceux des lanceurs de sorts et des objets magiques)
  encounters/
  campaigns/   les campagnes du récit, une par dossier (campaign.tres, passages/, handouts/)
  unarmed_strike.tres  la frappe à mains nues, commune à tous
scenes/        title, menu, story, combat, defeat, options, credits
ui/            composants réutilisables, Theme commun, textes et palette
assets/        tuiles, sprites, interface, police et sons (voir assets/CREDITS.md)
tests/         gdUnit4, par couche : rules/, data/, autoload/, scenes/, ui/
  helpers/     suites de base, dés truqués, fiches de test
  fixtures/    fichiers de référence (sauvegardes, enregistrements, traces de dés)
docs/          architecture, règles et tests, écarts de règles, plans
scripts/       outils en ligne de commande
```

## Exporter le jeu

Les presets « Windows Desktop » et « Linux » sont dans `export_presets.cfg`. Chacun produit un exécutable unique, données intégrées, dans `build/` (ignoré par Git). Les dossiers `tests/`, `addons/`, `docs/` et `scripts/` sont exclus du jeu exporté.

1. Installer les modèles d'export de Godot 4.7.2 : menu **Éditeur > Gérer les modèles d'export > Télécharger et installer**. Pour Windows seul, il suffit de copier `version.txt` et les fichiers `windows_*_x86_64*.exe` de l'archive `.tpz` dans `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
2. Menu **Projet > Exporter…**, choisir le preset, puis **Exporter le projet** (décocher « Exporter avec le débogage »).

En ligne de commande :

```sh
godot --headless --path . --export-release "Windows Desktop" build/windows/ProjetPhenix.exe
godot --headless --path . --export-release "Linux" build/linux/ProjetPhenix.x86_64
```

L'exécutable Windows porte l'icône du jeu, sa version (`config/version` de `project.godot`) et ses métadonnées (nom, éditeur, mentions). Il n'est pas signé : SmartScreen peut afficher un avertissement au premier lancement (« Informations complémentaires » puis « Exécuter quand même »).

## Publier une version

Le workflow `.github/workflows/release.yml` exporte le jeu pour Windows et Linux et publie les archives dans une Release GitHub, à chaque tag de version :

1. Mettre la même version dans `project.godot` (`config/version="1.2.0"`) et dans `export_presets.cfg` (`application/file_version` et `application/product_version`, avec un `.0` de plus : `1.2.0.0`). Un test vérifie qu'elles concordent.
2. Fusionner dans `main`, puis poser et pousser le tag :

```sh
git tag v1.2.0
git push origin v1.2.0
```

La Release « Projet Phénix 1.2.0 » apparaît avec `ProjetPhenix-1.2.0-windows.zip` et `ProjetPhenix-1.2.0-linux.tar.gz`, et des notes tirées des PR fusionnées, classées selon leur label (`nouveauté`, `correction`, `technique`, `documentation` : voir `.github/release.yml`). Le workflow refuse un tag qui ne correspond pas à la version du projet. Il lance d'abord les tests et le lint (`tests.yml`) : rien n'est exporté ni publié s'ils échouent. Seul le dernier job, qui publie, a le droit d'écrire dans le dépôt.

Les nouveautés de chaque version sont résumées dans `CHANGELOG.md`, à compléter dans la PR qui prépare la version.

Pour vérifier l'export sans rien publier : onglet **Actions**, workflow **Release**, **Run workflow**. Les archives sont alors téléchargeables dans les artefacts du lancement.

## Rejouer un combat

Chaque combat est enregistré au fil des choix du joueur dans `user://replays/last_combat.json` (sous Windows : `%APPDATA%\Godot\app_userdata\Projet Phénix\replays\`). Le fichier contient la graine des dés, la situation de départ du groupe et ses choix ; l'IA et les dés étant déterministes, cela suffit à reproduire tout le combat. Il est écrit après chaque choix : il reste utilisable si le jeu est quitté en plein combat.

Pour rejouer le dernier combat :

```sh
godot --path . -- --replay=user://replays/last_combat.json --speed=2
```

Le combat se rejoue sous les yeux, puis la console dit s'il aboutit au même résultat que l'enregistrement (`[démo] rejeu : conforme…`) avant de quitter. Si les règles ou l'IA ont changé depuis, le rejeu s'arrête au premier choix qui ne correspond plus et le signale. Joint à un rapport de bug, ce fichier permet de reproduire exactement la partie.

## Signaler un bug

F9, à tout moment, enregistre un paquet de bug dans `user://reports/<date>/` (le dossier s'affiche en haut de l'écran) : une capture, la sauvegarde, le dernier combat enregistré et une fiche (version, palette, vitesse des combats, système). Joint à un ticket, il permet de reproduire ce que le joueur voyait.

## Tests par des agents

Des agents bêta-testeurs jouent le jeu exporté sans en connaître le code et ouvrent des tickets (label `qa`). Ils reçoivent seulement le kit de `qa/` (sa marche à suivre, un client et leur profil : l'arbitre vérifie les règles, le casseur cherche à faire tomber le jeu). Lancé avec `-- --qa`, le jeu ouvre en local le pont des testeurs (`ui/qa_bridge.gd`) : des captures, les textes visibles, des clics et des touches, rien qui lise l'état du jeu. Lancement et tri : `docs/qa.md`.

## Enchaînement des écrans

- `SceneRouter` (autoload) est le seul point d'entrée pour changer de scène, avec un fondu au noir.
- `GameState` (autoload) tient la partie du récit (`StoryRun`, sur la campagne choisie au menu parmi celles de `data/campaigns/`) : le passage en cours, l'état du groupe (PV, ressources, flèches, dés de vie) et les monstres étudiés. L'écran du récit joue les répliques du passage, puis ses choix, son combat ou la fin ; un passage peut offrir un repos, court ou long, et remplir ou vider la bourse, ce que le narrateur raconte après ses répliques. Les dés du récit sont sauvegardés : recharger ne change pas l'issue d'un test.
- Une défaite sans passage de défaite mène à l'écran de défaite : « Réessayer le combat » relance le combat à l'identique.
- Quitter un combat en cours le fait recommencer au prochain « Continuer ».

## Sauvegarde et options

- Sauvegarde automatique à chaque nouveau passage du récit, dans `user://save_1.json` (sous Windows : `%APPDATA%\Godot\app_userdata\Projet Phénix\`). Pas de sauvegarde en plein combat ni au milieu d'un test.
- La sauvegarde retient la campagne jouée (version 8 ; une sauvegarde plus ancienne est une partie des gobelins).
- Écriture atomique (fichier `.tmp` puis renommage) et champ `version` avec migrations. Un fichier illisible ou d'une version inconnue affiche un message et grise « Continuer ».
- Seul du JSON validé champ par champ est lu depuis `user://`, jamais une Resource.
- Les options (volumes général, musique et effets, plein écran, texte agrandi, palette, vitesse des combats, choix en combat) sont dans `user://settings.cfg`, indépendamment de la sauvegarde. Le fichier porte sa version : celui d'avant la 1.9.0 est relu par migration (le jeu décide pour le joueur seulement si aucun de ses anciens choix ne demandait) ; un réglage absent prend sa valeur par défaut.
- Palette : Couleur (par défaut : les dessins en couleur, les cadres en or brun et les titres en or), ou l'écran en deux tons, avec des dessins en noir et blanc : Crème sur noir, Ambre, Vert phosphore, Sépia et Papier (de l'encre sombre sur un fond clair). Elle s'applique aussitôt, aux infobulles et aux listes déroulantes comme au reste. Un joueur qui avait choisi une palette la garde ; celui qui n'en avait choisi aucune passe en couleur.

## Conventions

L'organisation du code (couches, flux d'une action, composants de la scène de combat) est décrite dans `docs/architecture.md`.

- GDScript typé partout : les avertissements `untyped_declaration`, `unsafe_property_access` et `unsafe_method_access` sont réglés en erreur.
- Guide de style GDScript officiel, lignes de 120 caractères au plus. `scripts/lint.sh` vérifie le formatage (gdformat) et le lint (gdlint), avec gdtoolkit 4.5.0 (voir « Prérequis ») ; `scripts/lint.sh --fix` reformate d'abord. La CI fait la même vérification. Réglages : `gdlintrc`, `tests/gdlintrc`, `gdformatrc`.
- Fichiers et dossiers en snake_case, classes en PascalCase via `class_name`, signaux au passé (`turn_ended`), constantes en UPPER_SNAKE.
- Rendu Compatibility, résolution de base 1280×720, stretch `viewport` à échelle entière, aspect `keep` ; `Settings.fit_window` donne au jeu la taille de la fenêtre (échelle 1, sans lissage), pour remplir l'écran sans bande.
- Commits en français, un par étape cohérente.

## Son

Trois bus audio (`default_bus_layout.tres`) : Master, Music et Effects, réglables séparément dans les options. L'autoload `AudioManager` enchaîne les musiques en fondu et joue les bruitages ; la présentation les déclenche à partir des événements du moteur. Sans écran (tests, intégration continue), il garde l'état sans rien jouer.

## État du jeu

Critères d'acceptation de la v1 :

- Partie complète depuis l'exécutable exporté (titre, menu, intro, deux combats, outro, retour au menu) : vérifié par le commanditaire, partie jouée sur la 1.7.
- La défaite propose de réessayer, et le réessai repart d'un combat propre : vérifié.
- Quitter puis Continuer reprend à la dernière étape franchie : vérifié, y compris après fermeture du jeu.
- Le journal affiche chaque jet avec son détail : vérifié et couvert par des tests.
- Tous les tests passent en ligne de commande : `scripts/test.sh`.
- Ajouter un ennemi ne demande que de modifier une rencontre de `data/encounters/` (une entrée de plus dans `enemies`) : c'est ainsi qu'est construite la bande.
- Depuis la 1.8.0, une arme, une armure, un objet magique ou une capacité d'une sorte déjà connue du moteur s'ajoute aussi par un `.tres`, donné ensuite à une fiche (`data/weapons/`, `data/armor/`, `data/magic_items/`, `data/features/`).

Les simplifications de règles sont listées dans `docs/rules-deviations.md`.

## Licence et attribution

Le code du jeu (scripts GDScript, scènes, outils et tests) est publié sous licence MIT : voir `LICENSE`. Les contenus repris d'ailleurs gardent leur propre licence, détaillée ci-dessous et dans `assets/CREDITS.md` : règles du SRD 5.2.1 (CC-BY-4.0), graphismes et sons (CC0), polices Press Start 2P et Silkscreen (OFL) et Pixel Operator (CC0), gdUnit4 (MIT), aventure de Freeport (Open Game License 1.0a).

Le projet n'accepte pas de contributions pour l'instant. Les rapports de bug sont les bienvenus dans les issues ; une faille de sécurité se signale en privé (voir `SECURITY.md`).

Les règles proviennent du System Reference Document 5.2.1, publié sous licence Creative Commons CC-BY-4.0. Mention d'attribution officielle, recopiée telle quelle depuis le SRD :

> This work includes material from the System Reference Document 5.2.1 (“SRD 5.2.1”) by Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

Elle est aussi affichée dans l'écran Crédits, avec la licence de Godot Engine et de ses composants tiers.

gdUnit4 est distribué sous licence MIT (voir `addons/gdUnit4/LICENSE`).

L'histoire de Freeport, « Le bibliothécaire disparu », est adaptée de *Death in Freeport*, de Chris Pramas (© 2000, 2004, 2006 Green Ronin Publishing), édition True20. Son éditeur déclare contenu ouvert tout le texte de l'aventure, qui se reprend donc sous l'Open Game License 1.0a. Le texte de la licence et ses mentions de copyright (section 15), complétées pour notre adaptation, sont dans `LICENSES/OGL-1.0a.txt`, livré avec le jeu et affiché par l'écran Crédits. Notre adaptation est elle aussi du contenu ouvert sous cette licence : les passages de `data/campaigns/freeport/`, traduits et convertis aux règles du SRD 5.2.1, et les fiches tirées de l'aventure (la rencontre `press_gang`, les racoleurs `press_ganger` et leur chef `press_boss`, les hommes-serpents `serpent_degenerate`, la rencontre `serpent_temple`, Milos `milos` et les servants du temple `temple_servant`). « Death in Freeport » et « Freeport: The City of Adventure » sont des marques de Green Ronin Publishing : le jeu ne s'en sert ni comme titre ni comme argument, et n'est ni un produit de Green Ronin ni approuvé par elle.
