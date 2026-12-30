# Journal des versions

Toutes les évolutions notables du projet sont consignées ici. Le format suit [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) et le projet respecte le [versionnage sémantique](https://semver.org/lang/fr/). Les écarts aux règles du SRD 5.2.1 sont détaillés dans `docs/rules-deviations.md`.

## [Non publié]

### Corrigé

- Dans le récit, Échap à « Qui s'en charge ? » revenait bien aux choix, mais ouvrait aussi le menu Pause ; dans l'historique, il ouvrait le menu Pause sans fermer l'historique. Échap ne fait plus que revenir en arrière, et l'historique passe devant les choix en attente. Trouvé par l'agent bêta-testeur casseur.
- Les neuf questions à Milos, au temple, montaient jusqu'au bouton Historique et le recouvraient. Une longue liste de choix s'arrête désormais sous la barre du haut et défile. Trouvé par l'agent bêta-testeur casseur.
- Pendant la visée de Bénédiction, recliquer une créature déjà choisie annulait tout le sort, sans un mot. Elle est désormais retirée des cibles, et la visée continue. Trouvé par l'agent bêta-testeur casseur.
- Quitter un combat en cours le fait recommencer au prochain « Continuer », mais rien ne le disait. En combat, le menu Pause le dit désormais sous « Retour au menu ». Trouvé par l'agent bêta-testeur casseur.
- « Tour de Alaina » devient « Tour d'Alaina » : la préposition s'élide devant une voyelle, dans le bandeau du tour et quelques lignes du journal. Remarqué par l'agent bêta-testeur casseur.

### Technique

- Le pont des testeurs ne liste plus, dans `screen`, un texte effacé par sa transparence (la consigne « Clic ou Entrée » du récit, pendant les choix).
- uv passe en 0.14, et la CI lit sa version dans `mise.toml` : le test qui comparait les deux n'a plus d'objet.

## [1.15.1] - 2026-12-23

Corrige ce qu'a trouvé l'agent bêta-testeur casseur dans la 1.15.0 : un écran qui perdait son panneau de gauche après l'échange d'initiative d'Alert, Bénédiction toujours grisée, un menu trop long qui poussait l'écran, Espace qui finissait le tour du héros suivant, et quatre défauts d'affichage. Ni la sauvegarde (version 8) ni les enregistrements de combat (version 7) ne changent de format.

### Corrigé

- Accepter l'échange d'initiative d'Alert dans un combat nombreux (la presse) faisait disparaître le panneau de gauche, ses actions et le bouton du journal : la barre d'initiative, refaite pour le nouvel ordre, comptait un instant les anciennes pastilles avec les nouvelles, et gardait ensuite cette largeur double. Elle ne peut plus s'élargir au-delà de ce qu'elle reçoit. Trouvé par l'agent bêta-testeur casseur.
- Bénédiction restait grisée dans le menu des sorts, avec « Aucun ennemi à portée » : le jeu l'essayait sur trois fois le même ennemi, ce que le sort refuse. Elle se lance désormais dès que le lanceur a un emplacement et une main libre ; ses cibles, lui compris, se choisissent ensuite. Trouvé par l'agent bêta-testeur casseur.
- Une page trop longue du menu de combat (les actions du Roublard, quand Chercher et Ramasser s'y ajoutent) grandissait le panneau de gauche et poussait tout l'écran vers le haut : la barre d'initiative et le bouton du journal sortaient de l'écran. La page défile désormais dans son panneau, comme les réponses d'une question. Trouvé par l'agent bêta-testeur casseur.
- Espace finissait le tour d'un héros qui venait de commencer : l'appui qui faisait défiler les actions adverses en Pas à pas, ou qui finissait le tour du héros précédent, emportait aussi le suivant. Au début du tour d'un héros, la touche Fin de tour est ignorée pendant une seconde ; le bouton répond tout de suite. Trouvé par l'agent bêta-testeur casseur.
- Dans la palette Papier, l'interrupteur coché du texte agrandi (Réglages) devenait une bande noire où son libellé ne se lisait plus, dès que la souris le quittait ; survolé, son libellé disparaissait aussi. Il garde désormais le fond clair des autres boutons, coché ou survolé. Remarqué par l'agent bêta-testeur casseur.
- Au choix de l'histoire, le message du menu (« Histoire terminée… ») restait affiché par-dessus le bouton Retour. Il se cache pendant le choix. Remarqué par l'agent bêta-testeur casseur.
- La bulle de l'action Magie ou d'un sort grisés faute de cible disait seulement « Choix impossible. » ; elle dit désormais qu'aucun ennemi n'est à portée. Remarqué par l'agent bêta-testeur casseur.
- La bulle d'un pion revenait parfois au début du tour d'un héros, la souris posée sur un panneau : le plateau croyait la souris encore sur la dernière case survolée. Il la sait désormais partie dès qu'elle passe sur l'interface ou quitte la fenêtre. Remarqué par l'agent bêta-testeur casseur.

### Technique

- Le kit des testeurs (`qa/`) suit la deuxième session : le testeur ne cherche plus les doublons (la page des issues lui est refusée), les défauts connus du moteur y sont dits, et le choix de l'histoire, le bouton Documents du menu Pause et une liste ouverte mal lue rejoignent les pièges.

## [1.15.0] - 2026-12-22

Les premiers agents bêta-testeurs : le jeu exporté se pilote de l'extérieur, et le joueur enregistre un paquet de bug par F9. Corrige ce qu'a trouvé le premier testeur, dont l'écran qui débordait à 1280 × 720 dans le combat de la presse. Ni la sauvegarde (version 8) ni les enregistrements de combat (version 7) ne changent de format.

### Ajouté

- F9, à tout moment, enregistre un paquet de bug (capture, sauvegarde, dernier combat, version et réglages) et affiche son dossier : de quoi reproduire ce que le joueur voyait.

### Corrigé

- À la taille de base (1280 × 720), une rencontre nombreuse (la presse : douze combattants) élargissait la barre d'initiative au-delà de l'écran : le panneau de gauche et ses questions (*Bouclier*, Savage Attacker) sortaient de l'écran, et le jeu semblait figé. Les pastilles se resserrent désormais jusqu'au sprite seul ; une pastille étroite tait le nom ou l'état qui n'y tient pas, et la bulle de survol les donne. Trouvé par le premier agent bêta-testeur.
- Le don Alert ne propose plus d'échanger son initiative avec un allié au même total : l'échange ne faisait que choisir l'ordre de l'égalité, que le joueur choisit déjà.
- L'enquête disait toujours Lucius disparu « depuis deux jours », même après une nuit passée à l'auberge ; elle ne compte plus les jours.

### Technique

- Le pont des testeurs (`--qa`, `ui/qa_bridge.gd`) : le jeu exporté se joue de l'extérieur, en local, comme par un joueur (captures, textes visibles, souris, clavier), sans rien lire de son état. Le kit `qa/` (marche à suivre, client, profils de l'arbitre et du casseur) est tout ce que reçoit un agent bêta-testeur ; `docs/qa.md` dit comment le lancer et trier ses tickets.
- Le kit après le premier essai : le testeur, sans compte GitHub, écrit ses tickets dans son compte rendu, et ils sont publiés au tri ; le jeu se télécharge par un lien ; les pièges relevés (Entrée valide le bouton qui a le focus, une question qu'on ne voit pas) sont décrits. Le tri gagne une classe « côté moteur ».

## [1.14.0] - 2026-12-21

Le retour de la couleur, demandé après les premières parties : le jeu s'affiche de nouveau en couleur par défaut, avec les dessins des premières versions, un décor par rencontre et une interface aux cadres d'or brun. Le plateau, le zoom et la mise en page ne changent pas, et les palettes en deux tons restent dans les options. Ni la sauvegarde (version 8) ni les enregistrements de combat (version 7) ne changent de format : une partie commencée en 1.13 se poursuit.

### Ajouté

- La palette Couleur, désormais celle par défaut : l'écran garde ses couleurs (plus de filtre en deux tons), le décor du plateau vient de Tiny Town, de Kenney, comme aux premières versions, et les icônes des actions et des effets prennent les couleurs du 1-Bit Pack. Les pions et les portraits viennent de Tiny Dungeon, de Kenney, comme aux premières versions : les héros et les gobelins retrouvent leur dessin d'origine, les Boucliers jaunes portent du jaune, Milos une robe noire, et les créatures que le pack n'a pas (l'homme-serpent, le squelette) sont des personnages recolorés. Les palettes en deux tons (Crème, Ambre, Vert phosphore, Sépia, Papier) restent dans les options, avec leurs dessins en noir et blanc ; on passe de l'une à l'autre en plein combat. Un joueur qui avait choisi une palette la garde.
- Chaque rencontre a son décor, en couleur comme en noir et blanc : la forêt pour les gobelins, les quais pour la presse, la rue pour les Boucliers jaunes, les souterrains (dalles de sable, blocs de pierre, gravats, murs de briques) pour les hommes-serpents, le trésor et le temple. En couleur, l'anneau sous les pieds d'un pion est bleu pour un allié et rouge pour un ennemi, comme la marque de la pastille d'initiative et du bandeau de tour ; il garde ses dents pour l'ennemi.
- Avec la palette Couleur, l'interface se réchauffe aussi : les cadres des panneaux et des boutons prennent l'or brun des panneaux de bois des premières versions, le bouton survolé se remplit de cette couleur, et les titres, le nom de celui qui parle et celui du personnage passent en or. Le texte reste clair ; les palettes en deux tons ne changent pas.

### Technique

- `Art` (`ui/art.gd`) choisit entre les deux jeux de dessins : chaque image de `assets/` peut avoir sa version en couleur au même chemin sous `assets/color/`, de même taille (vérifié par un test).
- `EncounterDef.scenery` nomme le décor d'une rencontre (`forest`, `docks`, `street`, `dungeon`, la forêt par défaut) ; la planche du plateau (`tiles/board.png` et sa version en couleur) a une rangée par décor, aux mêmes rôles dans chaque rangée, et `BoardView` y prend la sienne.

## [1.13.1] - 2026-12-21

La version à jouer de bout en bout : deux combats qui pouvaient rester bloqués sont corrigés, et deux rencontres de Freeport sont réglées d'après le simulateur (`scripts/balance.gd`). Ni la sauvegarde (version 8) ni les enregistrements de combat (version 7) ne changent de format : une partie commencée en 1.13.0 se poursuit.

### Modifié

- Les Boucliers jaunes ont un épéiste de moins (celui qui coupait la retraite) : en simulation, le groupe gagnait 62 % des combats, il en gagne 77 %, et les morts sont moins nombreuses.
- Au temple de l'Innommable, les servants de Milos portent leur cotte d'écailles (CA 15, comme dans l'aventure) et sont trois au lieu de deux : enchaîné après la partie III, le combat final était gagné plus de neuf fois sur dix en simulation, il l'est environ huit fois sur dix.

### Technique

- `scripts/balance.gd` mesure la difficulté des rencontres de Freeport : chaque combat joué par l'IA des deux camps, puis la partie III enchaînée sans repos.

### Corrigé

- Plus d'ennemi debout, un allié mourant : le relever par un sort de soins, une potion ou l'Étincelle divine finit maintenant le combat. Jusqu'ici, seule la stabilisation le finissait, et le groupe jouait ses tours sans fin.
- Un personnage paralysé (Immobiliser un humanoïde), renvoyé ou somnolent ne se voit plus proposer Bouclier ni sa réaction préparée quand on l'attaque : il récupère sa réaction à son tour, mais neutralisé il ne peut pas la prendre. La fenêtre s'ouvrait, le moteur refusait ensuite les deux réponses, et le combat restait bloqué.

## [1.13.0] - 2026-12-21

Le bibliothécaire disparu, complet : les quatre héros passent au niveau 2 la nuit qui suit les Boucliers jaunes, avec les capacités de leur classe (Fougue et Esprit tactique, Ruse, Conduit divin, Source de magie et Métamagie) et de nouveaux sorts (Bouclier de la foi, Sommeil). La partie III les mène de la maison murée aux souterrains de la secte : le carrefour et ses hommes-serpents, la salle d'initiation, le trésor gardé par des squelettes, la bibliothèque de Milos, puis le temple de l'Innommable, où Milos les attend avec Immobilisation de personne et Injonction. L'histoire finit avec Lucius sauvé et Egil qui paie. Ni la sauvegarde (version 8) ni les enregistrements de combat (version 7) ne changent de format.

### Ajouté

- Freeport, le début de la partie III : au matin qui suit la montée de niveau, deux pistes mènent à la maison murée. Au Goéland noir, on trouve Enzo (en le demandant, si Rittoro l'a nommé, ou par la Perception), on le suit ou on l'aborde, et il avoue tout ce qu'il sait. Ou l'on file Milos dans le marché (Discrétion contre sa Perception passive, puis Perception pour ne pas le perdre). À la maison, on crochète la serrure (Escamotage DD 15) ou on enfonce la porte, à grand bruit ; dans la cave, des traces (Survie DD 20) ou un loquet (Investigation DD 15) révèlent le tonneau qui cache l'escalier. Être repéré, enfoncer la porte ou éventrer les tonneaux alerte la secte, ce qui comptera au carrefour.
- La compétence Survie, dans le récit.
- Freeport, le carrefour sous la maison murée et la grotte des hommes-serpents. Une fosse couverte guette le premier qui passe (Investigation DD 20 pour la voir ; sinon, Rollo, en tête, fait une sauvegarde de Dextérité DD 15 ou tombe, 1d6 dégâts). Puis les hommes-serpents dégénérés sortent d'une porte secrète : cinq, en embuscade, si la secte a été alertée en chemin ; trois, qui arrivent, sinon. Vaincus, leur tunnel mène à leur grotte et à son bassin noir.
- L'homme-serpent dégénéré, sur le bloc du Warrior Infantry : une lance, un bouclier (CA 13), Pack Tactics, et une morsure venimeuse (1d4 + 1 de poison, Empoisonné sur une sauvegarde de Constitution DD 11 ratée). Au contact, il mord ; de loin, il lance sa lance. Escarmouches `serpent_crossroads` et `serpent_ambush`.
- Freeport, la salle d'initiation et le trésor de la secte, derrière les portes du carrefour. La salle peinte en noir sous un ciel d'étoiles : ses chandeliers d'argent et ses encensoirs (110 po), ce qu'on sait de l'Innommable (Religion DD 15), et son gong, qu'il vaut mieux ne pas frapper (sauvegarde de Sagesse DD 15 pour chacun, ou 1d6 dégâts psychiques). Le trésor, gardé par quatre squelettes : ses coffres (Escamotage DD 15, sinon on les brise, et la potion se perd), 1 660 po, un Bouclier +1 que Thorgrim passe à son bras, une potion de soins pour Rollo, et derrière les tentures une Lance +1.
- Milos, sur le bloc du Cultist Fanatic : sa Lame du pacte (1d8 + 2, plus 2d6 dégâts nécrotiques), et Immobilisation de personne une fois par jour (sauvegarde de Sagesse, ou paralysé tant qu'il garde sa Concentration ; la cible refait sa sauvegarde à la fin de chacun de ses tours). Ses deux servants, sur le bloc du Cultist, tirent à l'arbalète. Escarmouche `serpent_temple` : le temple de la secte, ses piliers et son autel, que le récit amènera ensuite.
- Freeport, la fin de l'histoire : la porte double du couloir ouvre sur le temple de l'Innommable, où Milos et ses deux servants attendent le groupe (rencontre `serpent_temple`). Vaincu, Milos se révèle homme-serpent. Derrière l'autel, Lucius, ligoté et mourant : on panse ses plaies (Médecine DD 10) ou Thorgrim prie sur lui. Il raconte sa captivité ; Egil paie le reste du salaire (40 po chacun), et l'histoire finit.
- Injonction, le second sort de Milos, deux fois par jour : la cible fait une sauvegarde de Sagesse ; ratée, au début de son prochain tour, elle se jette à plat ventre et son tour passe aussitôt. Seul l'ordre « à plat ventre » est joué. Milos immobilise d'abord, puis donne ses ordres à ceux qui tiennent encore debout.
- La condition Paralysé : ni déplacement, ni action, ni réaction ; échec automatique aux sauvegardes de Force et de Dextérité ; les attaques contre lui ont l'avantage, et une touche au contact est un critique. Le tour d'un personnage paralysé passe tout seul.
- Freeport, la bibliothèque de Milos, derrière la seconde porte du couloir : le Livre de l'Innommable, que Thorgrim peut ouvrir (sauvegarde de Sagesse DD 15, ou 2d6 dégâts psychiques), des titres qu'on ne lira pas, et une lettre signée N'Tal, qui rejoint les documents.
- Un bouclier trouvé remplace celui de la fiche : il compte dans la CA et se garde d'un combat à l'autre, et dans la sauvegarde.
- Renvoi des morts-vivants, l'autre effet du Conduit divin de Thorgrim : par son action, chaque mort-vivant ennemi à 30 ft fait une sauvegarde de Sagesse ; raté, il est effrayé et neutralisé (« Renvoyé ») pendant une minute, et fuit Thorgrim à chacun de ses tours. Des dégâts y mettent fin pour lui, et pour tous si Thorgrim tombe ou meurt. Bouton dans Capacités. En mode démo, Thorgrim renvoie dès que deux morts-vivants sont à portée.
- Le squelette, sur le bloc du Skeleton : épée courte et arc court, CA 14, 13 PV, vulnérable aux dégâts contondants, immunisé contre le poison, Empoisonné et l'Épuisement (Sommeil ne le prend pas). Escarmouche `skeleton_treasury` : quatre squelettes dans le trésor de la secte, que le récit amènera ensuite.
- Sommeil, le quatrième sort préparé de Malevir au niveau 2 : une sphère de 5 ft de rayon, centrée sur un coin de case à 60 ft. Chaque ennemi pris dedans fait une sauvegarde de Sagesse ; ratée, il est engourdi (ni action, ni réaction) jusqu'à la fin de son prochain tour, puis la refait ; ratée encore, il s'endort jusqu'à la fin du sort (Concentration, une minute). Des dégâts le réveillent, ou une créature à son contact qui le secoue de son action : les monstres vont réveiller leurs alliés endormis. Des ennemis tous endormis ou hors de combat, le combat est gagné.
- Métamagie, l'autre capacité de niveau 2 de l'Ensorceleur, avec deux options payées en points de sorcellerie. Sort prudent (1 point) : les alliés pris dans la zone d'un sort, autant que le modificateur de Charisme de Malevir (2), réussissent leur sauvegarde et ne subissent rien. Sort accéléré (2 points) : un sort d'une action se lance par l'action bonus, mais pas d'autre sort de niveau 1 ou plus ce tour-ci. Deux cases à cocher sous les sorts : l'option cochée part avec le sort suivant ; la bulle de visée d'un sort de zone dit qui est épargné.
- Source de magie, la capacité de niveau 2 de l'Ensorceleur : Malevir a 2 points de sorcellerie, qu'un repos long rend. Par son action bonus, 2 points font un emplacement de sort ; sans action, un emplacement redevient un point. Deux boutons dans Capacités. En mode démo, Malevir crée un emplacement quand il n'en a plus.
- Bouclier de la foi, le cinquième sort préparé de Thorgrim au niveau 2 : par son action bonus, une créature à 60 ft gagne +2 à sa CA tant qu'il garde sa Concentration, 10 minutes au plus. Le mode démo ne le lance pas : Thorgrim garde ses emplacements pour les soins et Bénédiction.
- Conduit divin, la capacité de niveau 2 du Clerc, et son Étincelle divine : par son action, Thorgrim rend 1d8 + 3 PV à un allié à 30 ft, ou inflige autant de dégâts radiants à un ennemi (sauvegarde de Constitution, la moitié si elle est réussie). Deux utilisations ; un repos court en rend une. Bouton dans Capacités, touche 7, puis on clique la cible. En mode démo, Thorgrim s'en sert pour relever un allié mourant quand Mot de guérison ne peut pas partir.
- Ruse (Cunning Action), la capacité de niveau 2 du Roublard : Alaina fonce, se désengage ou se cache par son action bonus, et garde son action. Les boutons Foncer, Se désengager et Se cacher prennent l'action bonus tant qu'elle reste, puis l'action du tour. En mode démo, elle s'en sert comme le gobelin de sa Fuite agile : se cacher avant d'attaquer, se désengager avant de reculer.
- Esprit tactique (Tactical Mind), l'autre capacité de niveau 2 du Guerrier : quand Rollo rate un test de caractéristique, en combat ou dans le récit, il peut y ajouter 1d10 ; une utilisation de Second souffle n'est dépensée que si le test réussit alors. « Décider pour moi » et le mode démo l'ajoutent toujours.
- Fougue (Action Surge), la capacité de niveau 2 du Guerrier : une fois son action prise, Rollo en prend une de plus ce tour-ci, sauf l'action Magie ; un repos court la rend. Bouton dans Capacités, touche U. En mode démo, il s'en sert pour frapper encore.
- Freeport, le niveau 2 : la nuit qui suit l'embuscade des Boucliers jaunes, à la Plume du Lettré, les quatre héros passent au niveau 2 (Thorgrim 17 PV, Rollo 20, Alaina 17, Malevir 16), puis se reposent. Thorgrim et Malevir ont trois emplacements de sort ; Malevir prépare aussi Vague tonnante. Les capacités de niveau 2 des classes viendront ensuite.
- Escarmouche : les fiches de niveau 2 des prétirés (`thorgrim_lvl2`, `rollo_lvl2`, `alaina_lvl2`, `malevir_lvl2`).

### Corrigé

- Un allié neutralisé (engourdi par Sommeil, renvoyé) ne compte plus pour Pack Tactics ni pour l'Attaque sournoise, et ne fait plus d'attaque d'opportunité, comme le veut la condition Neutralisé (Incapacitated).
- Les sauvegardes contre Sommeil ne font plus s'élancer le lanceur vers chaque cible, comme s'il les attaquait.
- Un ennemi qui s'enfuit au milieu d'un sort de zone ou d'une volée de Projectile magique (la presse, dès que le troisième racoleur tombe) ne subit plus la suite du sort : il a quitté le combat. Avant, il la subissait quand même, et l'écran de combat signalait une erreur.

### Technique

- Le banc de scénarios n'attend plus la main d'un joueur quand l'écran est le menu (après la fin de l'histoire).
- `Effect.COMMANDED` (Injonction) et `SaveSpells.start_turn` : au début du tour de la cible, à terre, puis fin du tour (`CombatState.advance_turn`) ; un sort à `save_effect` sans Concentration pose un effet jusqu'à ce qu'une règle le retire.
- `Effect.PARALYZED` et `Combatant.paralyzed`, `Combatant.is_helpless` (inconscient ou paralysé) ; `SpellDef.save_effect` et `SpellDef.target_creature_type` (`SaveSpells`, `SaveSpells.end_turn`) ; `WeaponRiderFeature`, des dés de dégâts en plus sur chaque touche d'une arme ; les sorts « X/Day » d'un monstre par `MagicInitiateFeature`, sans emplacement (`SpellcastingFeature.uses` à 0). L'IA lance un sort qui neutralise (règle 2 ter de `SpellTactics`).
- Le garde-fou du récit (`StoryCheck`) ne distingue plus deux situations par un drapeau, un objet ou la bourse que la suite ne lira plus : pour chaque passage, il ne garde que ce qu'un choix atteignable depuis lui lit encore. Un lieu aux actions facultatives, visité dans n'importe quel ordre, ne multiplie plus l'exploration (Freeport : 1 891 situations au lieu de 82 000, sous la limite de 20 000). `DataRegistry.armor` retrouve une armure ou un bouclier par son id.
- Immunités de conditions dans les fiches (`CharacterDef.condition_immunities`, `Conditions.is_immune`) et une règle commune de la condition Neutralisé (`Conditions.is_incapacitated`).
- Armes naturelles (`WeaponDef.natural`) : sans main, jamais tenues ni lâchées, rangées dans `data/natural_weapons/` ; une attaque d'opportunité peut s'en servir.
- `SleepSpell`, `Area.Shape.SPHERE` (`Area.sphere_cells`), `SpellDef.area_effect` ; `Effect.DROWSY` et `Effect.ASLEEP`, qui tient `Combatant.asleep` à jour (`Effects.ended`), compté par `is_down` ; `CombatantFellAsleepEvent`. Le centre de la sphère s'écrit dans l'enregistrement sous la clé `point` (`CastSpellAction.centered_on`).
- `WakeAction` (enregistrée `wake`), `CombatantWokenEvent` ; `SleepSpell.wake` (des dégâts ou une créature au contact) remplace `end_on_damage`, `SleepSpell.is_under`.
- `Metamagic` et `MetamagicFeature` (`Feature.METAMAGIC`), `MetamagicUsedEvent` ; `CastSpellAction.metamagic`, écrite dans l'enregistrement sous la clé facultative `metamagic` (une entrée sans elle se relit sans option) ; codes de refus `METAMAGIC_UNSUITED` et `QUICKENED_SPELL_LIMIT`.
- `CreateSpellSlotAction` et `ConvertSpellSlotAction` (enregistrées `create_spell_slot`, `convert_spell_slot`), `FontOfMagicUsedEvent`, `Feature.FONT_OF_MAGIC`, codes de refus `SPELL_SLOTS_FULL` et `SORCERY_POINTS_FULL`. Les lignes du journal des capacités de classe passent dans `FeatureLogTexts`.
- `EffectSpells` lance les sorts qui posent un effet le temps de la Concentration (Bénédiction, Bouclier de la foi) ; `BlessCastEvent` devient `EffectSpellCastEvent`. `Effect.SHIELD_OF_FAITH`, compté par `ArmorClass.of`.
- `DivineSparkAction` (enregistrée `divine_spark`), `DivineSparkUsedEvent`, `Feature.CHANNEL_DIVINITY` ; la visée `CombatSession.TargetingMode.DIVINE_SPARK`.
- `TacticalMindFeature`, `TacticalMindWindow`, `UseTacticalMindAction` et `DeclineTacticalMindAction` (enregistrées `use_tactical_mind`, `decline_tactical_mind`), `TacticalMindUsedEvent` ; `D20Test.add_tactical_mind`, `StoryTest.Question.TACTICAL_MIND`.
- `ActionSurgeAction` (enregistrée `action_surge`), `ActionSurgedEvent`, `CombatState.surged`, et deux codes de refus : `ACTION_NOT_USED`, `SURGED_ACTION_NOT_MAGIC`.
- `StoryEffect.Kind.LEVEL_UP` (avec `StoryEffect.character`, la fiche du niveau suivant) et `PartyMember.level_up` : un personnage change de fiche ; `StoryRun.definitions` suit, et `GameState.party_definitions()` rend celles de la partie, que le combat du récit reprend. Une sauvegarde relit la fiche de niveau 2 par la campagne (`CampaignDef.sheet_of`) : son format ne change pas.
- `Feature.uses_at(level)` : les utilisations d'une capacité au niveau du personnage ; les emplacements de sort suivent le tableau du SRD (`SpellcastingFeature.SLOTS_BY_LEVEL`).

## [1.12.0] - 2026-12-20

Le bibliothécaire disparu, parties I et II : une seconde histoire, adaptée d'une aventure publiée sous Open Game License, se joue à Freeport avec les quatre prétirés de niveau 1. Nouvelle partie demande laquelle jouer. Le groupe débarque, affronte la presse, accepte l'offre de frère Egil, s'installe à la Plume du Lettré, enquête dans la maison de Lucius, sur le port et au temple, puis tombe dans l'embuscade des Boucliers jaunes ; l'histoire s'arrête au soir du premier jour. Le texte de la licence et ses mentions sont livrés avec le jeu et affichés par l'écran Crédits. La sauvegarde passe en version 8 (elle retient l'histoire jouée) ; une sauvegarde plus ancienne se relit comme une partie des gobelins, dont l'histoire ne change pas.

### Ajouté

- Freeport, les Boucliers jaunes : au coucher du soleil, une bande de mercenaires tend une embuscade au groupe dans une rue. Deux épéistes au bouclier, deux arbalétriers (dont un sur un toit), l'adepte Belko, qui lance Trait de feu, et leur chef Rittoro, à la hache d'armes et au bouclier. Ils frappent pour tuer et s'enfuient dès que Rittoro tombe. Sur lui : une adresse, le Goéland noir, et une dague marquée d'un « L », que garde Alaina ; un test d'Intimidation (DD 10) lui fait nommer celui qui l'a payé. L'histoire s'arrête là, au soir du premier jour.
- Une rencontre peut nommer un chef : dès qu'il est hors de combat, les autres s'enfuient. Escarmouche : `--encounter=yellow_shields`.
- Hache d'armes (1d8 tranchants, Polyvalente 1d10).
- Freeport, l'enquête : une journée pour visiter, dans l'ordre qu'on veut, la maison de Lucius, le *Bloody Vengeance* et le temple du dieu du Savoir (et le phare de Drac, où il n'y a rien). Chez Lucius, des tests d'Investigation trouvent sa liste « à faire » (DD 15) puis son journal caché (DD 20), et la Perception (DD 15) remarque, à la cave, des meubles trop neufs. Au port, la Persuasion (DD 15) fait parler les quais ; on peut épier le navire, y monter en douce (Discrétion DD 15, des flèches si l'on est vu), renoncer à l'assaut, ou payer 10 po au capitaine Scarbelly, qui raconte Lucius et donne son billet. Au temple, Milos refuse l'accès au grand prêtre mais répond à neuf questions ; insister auprès des habitués fait reconduire le groupe dehors. Trois aides de jeu nouvelles se relisent à tout moment. L'histoire s'arrête au coucher du soleil, une fois les trois lieux vus.
- Compétence Investigation (Intelligence), pour les tests du récit ; la fiche du personnage la liste.
- Freeport, la suite : l'offre de frère Egil se discute. On l'accepte (dix pièces d'or chacun), on pose d'abord des questions, ou on refuse, et on va l'accepter le lendemain au temple. Egil raconte l'histoire de Lucius, puis répond une fois à chacune de cinq questions ; un test d'Intuition (DD 10) dit s'il est sincère. À la Plume du Lettré, l'auberge qu'il conseille, une tournée (1 po) et un test de Persuasion (DD 10) font entendre les rumeurs de la ville, et une chambre (1 po) offre un repos long. L'histoire s'arrête au départ de l'enquête.
- Deux histoires : Nouvelle partie demande laquelle jouer, avec son résumé. « La route de Pierrefeu » est l'histoire des gobelins. « Le bibliothécaire disparu » se passe à Freeport, avec les quatre prétirés de niveau 1. Ils débarquent sans le sou ; un test de Perception (DD 15) leur fait remarquer, dans la foule, un jeune homme en robe, et la presse les attaque. Gagné, le prêtre Egil s'approche ; perdu, ils se réveillent dans la cale d'un navire et s'en évadent. Les deux chemins mènent à l'offre d'Egil, à la taverne du Rat de cale, où l'histoire s'arrête pour cette version.
- Licences : l'aventure de Freeport est adaptée d'un texte publié sous Open Game License 1.0a. Le texte de la licence et ses mentions de copyright sont livrés avec le jeu (`LICENSES/OGL-1.0a.txt`) et affichés par l'écran Crédits, avec la source de l'aventure.
- Mode démo : `--campaign=freeport` joue l'histoire de Freeport ; sans l'option, la première du menu (les gobelins).

### Modifié

- Mode démo, dans le récit : au lieu du premier choix permis, la démo prend celui qui mène au passage lu le moins récemment (un passage jamais lu d'abord), pour explorer un lieu sans tourner en rond. Les parties des gobelins ne changent pas.
- La sauvegarde passe en version 8 : elle retient l'histoire jouée. Une sauvegarde plus ancienne est une partie des gobelins.

### Technique

- `CampaignDef` gagne `title`, `summary`, `order`, `credits` et `license_file` ; `DataRegistry.campaigns` (toutes les campagnes, dans l'ordre du menu) et `DataRegistry.campaign(id)` remplacent la campagne unique ; `GameState.new_game(campaign)` et `GameState.restore(…, campaign_id)` ; `ScenarioRunner.story(passage, campaign)`.
- Sauvegarde de référence `save-v8-1.12.0.json`, sur Freeport.
- `EncounterDef.leader` ; fiches `yellow_shield`, `yellow_shield_archer`, `rittoro`, `belko` ; aide `tests/helpers/freeport_fixtures.gd`.
- Les drapeaux d'un lieu de l'enquête s'effacent quand on le quitte : StoryCheck parcourt 2 553 situations pour Freeport (moins d'une demi-seconde au lancement du jeu).

## [1.11.0] - 2026-12-20

Magie et groupe de quatre : les quatre prétirés de l'aventure à venir (Thorgrim, Clerc nain ; Rollo, Guerrier gnome ; Alaina, Roublarde humaine ; Malevir, Ensorceleur elfe) se jouent en escarmouche, niveau 1, sorts compris. Le jeu gagne les sorts (emplacements, sorts mineurs, zones d'effet, soins, réaction, Concentration), les jets de sauvegarde des six caractéristiques, les conditions Empoisonné, Charmé et Effrayé, les résistances, les boucliers, les objets +1 et la potion de soins ; l'IA lance des sorts, et la presse, première rencontre de l'aventure, frappe pour assommer et fuit. L'histoire des gobelins ne change pas : les parties de démo des graines 42, 7 et 1234 restent identiques. Sauvegarde et enregistrements gardent leur format (version 7).

### Ajouté

- Sorts lancés avec un emplacement de sort : un lanceur de sorts a une page « Sorts » dans le menu de commandes, entre Attaquer et Capacités (elle n'apparaît que pour lui). Chaque sort s'y lance d'une ligne (icône du parchemin) ou de sa touche (C, puis B), puis d'un clic par fléchette ; sa bulle dit ce que fait le sort, ses composantes et les emplacements qui restent. Lancer un sort dépense l'action et un emplacement ; la composante verbale fait sortir le lanceur de sa cachette, la composante somatique demande une main libre. Le repos long rend tous les emplacements, et la fiche du personnage les compte (« Emplacements de sort : 1 / 2 »).
- Préparer un sort : la réponse « Projectile magique » de Préparer dépense l'emplacement tout de suite ; la Concentration garde le sort jusqu'au prochain tour, et le libérer au déclencheur ne coûte que la réaction.
- Les quatre prétirés de *Mort à Freeport*, fiches complètes de niveau 1 (espèce, historique, don d'origine, tableau standard du SRD), jouables en escarmouche (`--party=thorgrim_lvl1,rollo_lvl1,alaina_lvl1,malevir_lvl1`) :
  - Thorgrim, Clerc nain (Acolyte) : cotte de mailles, épée longue, Épargner les mourants, Mot de guérison, Soins par Magic Initiate, Robustesse naine ;
  - Rollo, Guerrier gnome (Soldat) : cuir clouté, deux marteaux légers en main et un arc court, Two-Weapon Fighting, Savage Attacker, Second souffle, Ruse gnome ;
  - Alaina, Roublarde humaine (Criminelle) : armure de cuir, deux épées courtes en main et une arbalète légère, Attaque sournoise, Alert, Skilled, Inspiration héroïque ;
  - Malevir, Ensorceleur elfe (Sage) : deux dagues, Trait de feu, Rayon de givre, Poigne électrique, Projectile magique, Mains brûlantes, et Bouclier par Magic Initiate, Sens aiguisés.
  Ils remplacent l'Ensorceleur et le Clerc provisoires (`sorcerer_lvl1`, `cleric_lvl1`) ; Rollo et Alaina ont leur pion.
- Magic Initiate : le sort de niveau 1 du don se lance une fois sans emplacement, puis avec un emplacement ; le repos long rend le lancer gratuit. La bulle du sort le dit, le journal aussi (« Soins (Magic Initiate, sans emplacement) »), et ce lancer ne compte pas pour le sort d'emplacement du tour.
- Polyvalente : une arme Polyvalente tenue à deux mains (l'autre main libre) frappe avec son dé plus gros au corps à corps ; la bulle de l'arme le dit (« Polyvalente (1d10 à deux mains) »).
- Two-Weapon Fighting : le modificateur de caractéristique s'ajoute aux dégâts de l'attaque de la main libre.
- Botte Nick : avec une arme Nick qu'il maîtrise, l'attaque de la main libre ne coûte pas l'action bonus (une seule attaque en plus par tour).
- Ruse gnome : avantage aux sauvegardes d'Intelligence, de Sagesse et de Charisme.
- Sorts offensifs de Thorgrim : Flamme sacrée (sort mineur, 60 ft : la cible fait une sauvegarde de Dextérité contre DD 13, sans abri ; ratée, 1d8 dégâts radiants, réussie, rien) et Éclair traçant (niveau 1, attaque de sort à distance, 120 ft, 4d6 radiants ; touchée, la cible est « Éclairée » : la prochaine attaque contre elle a l'avantage, qui que soit l'attaquant, jusqu'à la fin du prochain tour de Thorgrim). Au survol d'une cible, la bulle de Flamme sacrée donne sa chance de rater la sauvegarde. Nouvel effet « Éclairé », avec son pictogramme. Flamme sacrée ne se prépare pas (action Préparer) ; Éclair traçant, oui.
- Sorcellerie innée de Malevir, dans la page Capacités (touche 7) : par l'action bonus, deux fois par repos long, pour une minute (10 rounds, jusqu'au début de son tour du 11e round après). Pendant ce temps, ses attaques de sort ont l'avantage et le DD de ses sorts passe de 12 à 13 ; les bulles des sorts et les chances de rater une sauvegarde le comptent. Nouvel effet « Sorcellerie innée », avec son pictogramme.
- Résistances, vulnérabilités et immunités aux types de dégâts (SRD) : des dégâts d'un type auquel une créature résiste sont divisés par deux (arrondi en bas), doublés si elle y est vulnérable, ignorés si elle y est immunisée. Le journal le dit (« résiste aux dégâts de poison : 2 au lieu de 5 »), la bulle de dégâts montre ce qu'elle subit vraiment, et sa fiche les liste. Thorgrim a la Résistance naine : résistance au poison.
- Conditions Empoisonné, Charmé et Effrayé (SRD) : empoisonné, on a le désavantage à ses attaques et à ses tests ; effrayé, de même tant que la source de sa peur est en vue, et on ne s'en approche plus ; charmé, on ne peut ni attaquer son charmeur ni le viser d'un sort. Une arme peut en infliger une sur une touche, contre un jet de sauvegarde, jusqu'au début du prochain tour de l'attaquant : le journal donne la sauvegarde, la bulle de l'arme le dit. Thorgrim (Résistance naine) a l'avantage aux sauvegardes contre Empoisonné, Malevir (Ascendance féerique) contre Charmé. Trois effets nouveaux, avec leur pictogramme et leur entrée au glossaire.
- Bénédiction (sort de niveau 1 de Thorgrim, Concentration, une minute) : jusqu'à trois créatures à 30 ft, lui compris, ajoutent 1d4 à leurs jets d'attaque et de sauvegarde, jets contre la mort compris. On les choisit une à une dans la page Sorts ; le journal et la carte du jet donnent le d4 (« Bénédiction + 3 »), les chances affichées le comptent. La Concentration est généralisée : un autre sort qui la demande, ou un sort préparé, y met fin, comme des dégâts (sauvegarde de Constitution) ou la chute du lanceur ; le journal dit alors que Bénédiction prend fin. En démo, Thorgrim bénit le groupe dès le premier tour, s'il lui reste un emplacement pour soigner. Nouvel effet « Béni », avec son pictogramme.
- Boucliers : Thorgrim porte un bouclier (+2 à la CA, 18 avec sa cotte de mailles) ; il occupe une main tout le combat, si bien que son épée longue frappe d'une main (1d8). Son symbole sacré est peint sur le bouclier : la main du bouclier fait les gestes de ses sorts. La ligne « Mains » de la fiche montre le bouclier.
- Armes et boucliers magiques (SRD « Weapon, +1 », « Shield, +1 ») : le bonus d'une arme +1 s'ajoute à ses jets d'attaque et de dégâts (la carte du jet le montre : « + 1 magie »), celui d'un bouclier +1 à la CA. Nouveaux objets, pour le trésor de *Mort à Freeport* : lance (1d6 perforants, Lancer 20/60, Polyvalente 1d8, botte Sap), lance +1 et bouclier +1.
- Potion de soins (SRD) : dans la page Actions, quand on en porte une (touche P), on la boit ou on la fait boire à une créature au contact, par l'action bonus ; elle regagne 2d4 + 2 PV, et un mourant reprend connaissance. Les potions se comptent, et une potion bue ne revient pas au combat suivant. Personne n'en porte encore : le trésor de *Mort à Freeport* en donnera une.
- L'IA lance des sorts : en démo (`--autoplay`), les quatre prétirés jouent leurs sorts. Thorgrim relève un allié mourant par Mot de guérison (à défaut Épargner les mourants, puis Soins), lance Éclair traçant tant qu'il lui reste un emplacement à garder pour soigner, et frappe à l'épée au contact, Flamme sacrée sinon. Malevir libère sa Sorcellerie innée, brûle deux ennemis ou plus d'un coup de Mains brûlantes s'il n'y prend aucun allié, achève un ennemi par Projectile magique, et préfère Trait de feu à ses dagues, Poigne électrique au contact.
- Les deux rencontres des gobelins ont quatre cases de départ : les quatre prétirés y jouent en escarmouche (`--encounter=goblin_band --party=thorgrim_lvl1,rollo_lvl1,alaina_lvl1,malevir_lvl1`). L'histoire et ses parties de démo ne changent pas.
- La presse de *Mort à Freeport*, jouable en escarmouche (`--encounter=press_gang`) : sur un quai encombré de caisses et de cordages, sept racoleurs (bloc du Bandit, armés d'un gourdin) et leur chef (bloc du Tough, masse d'armes). Ils frappent pour assommer : un personnage qu'ils font tomber reste à 1 PV, inconscient, et ils le laissent en paix ; si tout le groupe tombe, c'est la défaite. Dès que trois d'entre eux sont hors de combat, les autres prennent la fuite (le journal le dit) et le combat est gagné. Le chef a Pack Tactics : avantage à son attaque si un allié debout est au contact de sa cible. Nouvelles armes : gourdin (Slow) et masse d'armes (Sap) ; deux nouveaux pions.
- Nouvelles armes et armure : épée longue, marteau léger, arbalète légère (Munitions, Chargement, Deux mains ; botte Slow), armure de cuir clouté.
- Glossaire : « Emplacement de sort » et « Composantes ».
- Sorts mineurs de l'Ensorceleur, lancés à volonté, sans emplacement : Trait de feu (attaque de sort à distance, 120 ft, 1d10 de feu), Rayon de givre (60 ft, 1d8 de froid, et 10 ft de vitesse en moins jusqu'au début de son prochain tour) et Poigne électrique (attaque de sort au contact, 1d8 de foudre, et la cible ne peut plus faire d'attaque d'opportunité jusqu'au début de son prochain tour). Ils sont en tête de la page Sorts, avant Projectile magique ; les quatre sorts se lancent aussi par C, B, Z et M. Le jet d'attaque de sort (Charisme + maîtrise : +4) suit les règles d'une attaque : avantage, désavantage (un ennemi au contact pour un sort à distance), abri, coup critique. Au survol d'une cible, la bulle donne la chance de toucher et les dégâts, comme pour une arme.
- Nouvel effet « Électrocuté » (Poigne électrique), avec son pictogramme : l'ennemi électrocuté ne menace plus les cases autour de lui.
- Un sort mineur se prépare aussi (action Préparer) : la Concentration le garde jusqu'au prochain tour, sans emplacement, et « un ennemi entre à portée » compte alors la portée du sort.
- Glossaire : « Sort mineur » et « Attaque de sort ».
- Sorts de zone de l'Ensorceleur : Mains brûlantes (cône de 15 ft, sauvegarde de Dextérité, 3d6 de feu) et Vague tonnante (cube de 15 ft, sauvegarde de Constitution, 2d8 de tonnerre, et 10 ft de poussée sur un échec). Ils se lancent par K et L, ou de leur ligne de la page Sorts, puis on pointe une direction : la zone s'allume sur le plateau (8 directions), la bulle dit qui elle prend, avec la chance de chacun de rater sa sauvegarde et ses dégâts moyens ; un clic lance le sort, un clic sur soi annule. Le DD des sorts de l'Ensorceleur est 12 (8 + Charisme + maîtrise). Chaque créature de la zone, alliés compris, fait sa sauvegarde dans l'ordre d'initiative, et la Chance du Halfelin peut s'intercaler ; les dégâts se lancent une fois pour tous, la moitié sur une réussite. Un décor qui coupe la vue arrête la zone ; un muret ou une créature devant donne +2 aux sauvegardes de Dextérité. Conventions de grille dans `docs/rules-deviations.md`.
- Un sort de zone ne se prépare pas (action Préparer).
- Glossaire : « Zone d'effet » ; « Jet de sauvegarde » donne le DD d'un sort.
- Clerc : Incantation par la Sagesse (DD 13 pour Thorgrim, deux emplacements), et son pion (un prêtre au bouclier).
- Sorts de soins du Clerc, lancés de la page Sorts (C, B, Z) puis d'un clic sur la créature : Épargner les mourants (sort mineur, 15 ft : un mourant devient stable), Soins (au contact, 2d8 + Sagesse) et Mot de guérison (par l'action bonus, 60 ft, 2d4 + Sagesse). On peut se soigner soi-même ; les anneaux n'entourent que les alliés blessés ou à terre, mais un clic sur n'importe quelle créature en vue la soigne. La bulle dit ce qu'elle regagnerait (« regagne 2d8 + 2 PV (11 en moyenne) »). Un allié à 0 PV qui regagne des PV reprend connaissance, et reste à terre.
- Un seul emplacement de sort par tour (Mot de guérison puis Soins, c'est non) : la ligne du second sort est grisée, et sa bulle dit pourquoi. Un sort mineur reste possible.
- La ligne d'un sort et sa bulle donnent son coût : « Action bonus » pour Mot de guérison.
- Glossaire : « Emplacement de sort » dit la règle d'un par tour ; « Stable » cite Épargner les mourants.
- Bouclier, sort de réaction de l'Ensorceleur : quand une attaque le touche, le jeu lui propose de le lancer (O / N), en disant si l'attaque manquerait alors. +5 à la CA jusqu'au début de son prochain tour, contre l'attaque qui l'a touché aussi (un 20 naturel touche quand même), et aucun dégât de Projectile magique. Il dépense la réaction et un emplacement de sort. Nouvel effet « Bouclier », avec son pictogramme ; la CA affichée (fiche, bulles) le compte. Sa ligne dans la page Sorts est grisée : il ne se lance que par la réaction. « Décider pour moi » le lance s'il fait rater l'attaque.

### Corrigé

- Un personnage qui n'a plus aucune arme (ses dagues lancées) attaque à mains nues : la scène ne perd plus son arme choisie.

### Technique

- `DamageDefenses` (`rules/combat/`) et `CharacterDef.damage_resistances`, `damage_vulnerabilities`, `damage_immunities` ; `HitPoints` les applique avant tout le reste (chute, dégâts massifs, Concentration) ; `DamageDealtEvent` gagne `rolled` et `defense`. Capacité `dwarven_resilience`.
- `Conditions` (`rules/combat/`) : effets `poisoned`, `charmed`, `frightened` (le charmeur et la source de la peur sont la `source` de l'effet) ; `WeaponDef.on_hit_condition`, `on_hit_save_ability`, `on_hit_save_dc` ; `SavingThrowAdvantageFeature.conditions` (Résistance naine, `fey_ancestry`) ; refus `Action.CHARMED_BY_TARGET`. Les suites d'une touche (maîtrises, effet du sort, condition) attendent la sauvegarde de Concentration de la cible (`HitPoints.apply_damage` prend une suite).
- Concentration généralisée : `Concentration.begin` et `end_round`, `Effect.spell` (le sort tenu), `Concentration.EFFECTS` (effets qui durent tant qu'elle dure), `ConcentrationLostEvent.spell` et la raison `REPLACED` ; `Ready.clear_readied` ne touche plus qu'à la Concentration d'un sort préparé. `BlessSpell` (`rules/magic/`), `SpellDef.target_effect` et `concentration_rounds`, `BlessCastEvent` ; `AttackResult.blessing`, `SavingThrowRolledEvent.blessing`, `DeathSaveRolledEvent.blessing`.
- Boucliers : `ArmorDef.Category.SHIELD` (`data/armor/shield.tres`), `CharacterDef.shield` et `holy_symbol_on_shield`, `Combatant.hand_count` et `gestures_with_shield` ; le test de parité des fiches distingue les objets par script et identifiant (le bouclier et le sort Bouclier ont le même).
- Objets magiques : `WeaponDef.magic_bonus` (dans `Combatant.attack_bonus_parts`, partie `BonusPart.Source.MAGIC`, et `WeaponDamage.modifier`, main libre comprise), `ArmorDef.magic_bonus` (dans `ArmorDef.armor_class_for`).
- Potion de soins : `PotionDef` (`data/magic_items/`, que le registre lit avec les objets à charges), `PotionAction` (RECORD `potion`), `PotionDrunkEvent` ; `Inventory.counts` et `consume`, potions comptées dans `PartyMember.extra_items` (un objet reçu dans l'histoire s'ajoute aux autres).
- `SpellTactics` (`rules/ai/`) : les sorts dans `EnemyAI.next_action` (soins, renfort, zone, emplacement, sort mineur), avant les armes ; un combattant sans sort joue comme avant (mêmes parties de démo).
- Rencontres : `EncounterDef.lethal` (les ennemis frappent pour assommer) et `EncounterDef.flee_threshold` (fuite au seuil d'ennemis hors de combat, événement `EnemiesFledEvent`, dans `CombatState.check_end`). Capacité `pack_tactics`, raison d'avantage `pack_tactics` ; `CombatState.has_ally_next_to`, que l'Attaque sournoise reprend. Les enregistrements ne changent pas.
- Sorcellerie innée : action `InnateSorceryAction` (enregistrée sous le type `innate_sorcery` : un nouveau type, que l'ancien format relit), effet `innate_sorcery`, raison d'avantage `innate_sorcery`. Une durée en rounds : `Effect.Expiry.ROUND_REACHED`, l'effet finit au début du tour de sa source au round `value` (`Effects.expire_rounds`). `AreaSpells.save_dc` prend l'état, pour compter les effets du moment.
- Sorts à sauvegarde sur une créature : `SaveSpells` (`rules/magic/`), `SpellDef.targeted`, événement `SaveSpellCastEvent` ; la sauvegarde garde la raison de celle d'un sort de zone. Effet `guided` et raison d'avantage `target_guided`. Les enregistrements ne changent pas.
- Prétirés : `WeaponDamage` (`rules/attack/`) donne le dé et le modificateur des dégâts d'une arme, pour la résolution, la prévision et la fiche ; `WeaponDef.versatile_damage_dice` et la propriété `loading`. Capacités `TwoWeaponFightingFeature` (accroche `adds_off_hand_modifier`), `SavingThrowAdvantageFeature` (accroche `grants_saving_throw_advantage`) et `MagicInitiateFeature` (`Features.free_cast_feature`) ; `AttackAction.uses_nick`. Les événements des sorts gagnent `free_cast`. Les fiches `sorcerer_lvl1` et `cleric_lvl1` disparaissent : elles n'ont jamais été publiées, aucun enregistrement ne les cite.
- La CA du combat est une question posée à l'état (`ArmorClass.of`), pour compter les effets du moment ; `AttackResolver.prepare_attack` la reçoit, `with_armor_bonus` rejoue le même d20 contre une CA relevée. Bouclier : `ShieldSpell`, fenêtre `ShieldWindow`, réponses `CastShieldAction` et `DeclineShieldAction` (enregistrées sous `cast_shield` et `decline_shield` : de nouveaux types, que l'ancien format relit), événement `ShieldCastEvent`, effet `shielded`, `SpellDef.CastingTime.REACTION`, raison `cast_as_reaction`.
- Les sorts et la caractéristique d'incantation passent de la capacité Incantation à la fiche (`CharacterDef.spells`, `spellcasting_ability`) : la capacité est partagée entre les classes, ses sorts ne le sont pas. `SpellDef` gagne `casting_time`, `healing_dice`, `stabilizes` ; nouvelle classe `HealingSpells` (`rules/magic/`) ; événements `SpellHealedEvent` et `SpellStabilizedEvent` ; raison `spell_slot_already_used`. `DiceExpression.average`. Les enregistrements ne changent pas : un sort de soins s'écrit comme un sort à une cible.
- L'effet de Projectile magique sort de l'action Magie vers `rules/magic/` (`MagicMissile`) ; la baguette garde ses règles d'objet (charges, main, poussière). Ses jets de dés restent dans le même ordre : les enregistrements et les journaux de la démo ne changent pas.
- Capacité `SpellcastingFeature` (Incantation : les sorts préparés, et les emplacements comptés comme ses utilisations) ; action `CastSpellAction` (enregistrée sous le type `cast_spell`) ; `ReadyAction` et `ReadiedPlan` gardent un sort d'emplacement préparé (`spell`, `release_spell`) ; événement `SpellSlotSpentEvent` ; raison `cast` de `CombatantRevealedEvent`. Les enregistrements gagnent un type d'action et un champ facultatif (`spell` de Préparer) : un ancien enregistrement se relit tel quel, sans changer de version. Le passage aux formats v8 (sauvegarde et enregistrement) attend les prétirés (G6).
- `SpellDef` gagne ses composantes (`verbal`, `somatic`).
- `SpellDef` gagne son jet d'attaque (`attack`, `effect_on_hit`) et `as_weapon`, qui joue le jet comme une attaque d'arme (`WeaponDef.spell`) ; `dart_damage` devient `damage_dice` ; un niveau 0 est un sort mineur. `SpellcastingFeature` gagne sa caractéristique d'incantation (`ability`). Nouvelle classe `SpellAttacks` (cible, effet d'une touche) ; `CastSpellAction.darts_for` devient `targets_for`, `spend_slot` devient `begin_casting`. Les enregistrements ne gardent que l'identifiant du sort : ils ne changent pas.
- Jets de sauvegarde des six caractéristiques : `SavingThrows.roll` n'est plus limité à la Force et à la Dextérité. La sauvegarde de Concentration y passe : `ConcentrationSaveRolledEvent` disparaît au profit de `SavingThrowRolledEvent` (raison `Concentration.REASON`) ; son journal et sa carte de jet ne changent pas.
- Zones d'effet sur la grille : `Area` (`rules/board/`) donne les cases d'un cône ou d'un cube par la règle de la demi-case ; `AreaSpells` (`rules/magic/`) joue un sort de zone (sauvegardes enchaînées, dégâts, poussée). `SpellDef` gagne `area_shape`, `area_feet`, `save_ability`, `push_feet` ; `SpellcastingFeature.save_dc` ; événements `AreaSpellCastEvent` et `SpellDamageRolledEvent` ; `SavingThrowRolledEvent.cover`. `CastSpellAction` gagne une direction, écrite dans l'enregistrement pour un sort de zone seulement (champ facultatif : les anciens enregistrements se relisent tels quels). `Grappling.push` prend un chemin, `Concentration.after_damage` et `HitPoints.apply_damage_then` une suite, pour enchaîner les créatures d'une zone.

## [1.10.0] - 2026-12-18

Livre-jeu : l'histoire des gobelins se joue comme un livre dont on est le héros. Après les répliques d'un passage viennent ses choix ; certains demandent un test de compétence, et le joueur choisit qui le tente, avec sa chance de réussir. Un passage peut aussi offrir un repos long, remplir ou vider la bourse du groupe, l'exposer à un danger (jet de sauvegarde, dégâts hors combat) ou lui donner un document à relire. L'histoire des gobelins gagne une fouille, une crête à longer, un éboulement, un butin et le registre de la caravane. Les combats ne changent pas : les parties de démo des graines 42, 7 et 1234 jouent les mêmes combats qu'en 1.9.0, avec les lignes du récit en plus. La sauvegarde passe en version 7 ; celle de la 1.9 est relue par migration.

### Ajouté

- Récit en livre-jeu : après les répliques d'un passage viennent ses choix (touches 1 à 9). Un choix qui demande un test de compétence affiche la compétence et la difficulté, puis demande qui le tente, avec la chance de réussir de chacun et l'allié qui l'aide (avantage) ; le jet s'affiche sur la carte de jet, et la Chance du Halfelin et l'Inspiration héroïque s'y proposent comme en combat.
- Bourse du groupe, en pièces d'or : affichée en haut à gauche du récit dès qu'elle contient des pièces. Un passage peut en faire gagner ou payer (le narrateur le dit), et un choix peut coûter des pièces : son prix s'affiche, et il est grisé tant que la bourse ne suffit pas. Les gobelins vaincus laissent 20 po.
- Repos long dans le récit, d'après le SRD : tous les PV, tous les dés de vie et toutes les utilisations des capacités reviennent (Second souffle, Inspiration héroïque). Une aube passe avec lui : la baguette de projectiles magiques regagne 1d6+1 charges, sans dépasser 7. Le narrateur dit ce que chacun a récupéré. L'histoire des gobelins n'en contient pas encore.
- Dangers dans le récit : un passage peut exposer tout le groupe, ou un personnage, à un jet de sauvegarde (les six caractéristiques). Chaque jet passe sur la carte de jet, avec la Chance du Halfelin et l'Inspiration héroïque ; les dégâts, lancés une fois, tombent sur ceux qui ont raté, et le narrateur raconte l'issue. Hors combat, un personnage à 0 PV est stabilisé et se relève à 1 PV ; si tout le groupe tombe, la partie est perdue, et l'écran de défaite propose de reprendre au dernier choix.
- Aides de jeu : un passage peut donner un document (lettre, registre, carte…). Le narrateur l'annonce, puis il s'ouvre d'office ; ensuite, le bouton « Documents » (D) du récit, ou la ligne « Documents » du menu pause, en combat aussi, rouvre tous les documents trouvés. Dans l'histoire des gobelins, la fouille réussie trouve le registre de la caravane, qui dit à qui la baguette était destinée.
- Éboulement dans l'histoire des gobelins : la crête ratée fait dévaler des pierres sur le groupe avant la bande (sauvegarde de Dextérité DD 12, 1d6 dégâts contondants pour ceux qui ratent).
- Deux choix dans l'histoire des gobelins. Après l'embuscade, il faut fouiller les caisses (Perception DD 10) pour trouver la baguette : un échec fait partir sans elle. Avant la bande, monter tout droit ou longer la crête (Discrétion DD 12) ; seul le récit change, le combat est le même.

### Modifié

- L'écran du dialogue devient l'écran du récit : même boîte de répliques (Tab passe les répliques du passage, H ouvre l'historique de tout ce qui a été lu), suivie des choix. L'introduction mène directement à l'embuscade.
- Le réglage « Choix en combat » devient « Choix pendant les jets » : il vaut aussi pour les tests du récit. Le fichier des options ne change pas.
- La sauvegarde passe en version 7 : elle garde la partie du récit (passage, drapeaux, passages lus, groupe, repos en attente, bourse, documents trouvés) et l'état des dés du récit : recharger la partie ne change plus l'issue d'un test. Une sauvegarde v6 reprend au même endroit ; arrêtée sur l'embuscade, elle reprend à l'introduction, qui finit sur ce combat.

### Technique

- Le banc de scénarios (`scripts/scenario.sh`) pilote aussi le récit : un scénario part d'un passage de la campagne (`r.story`), joue ses choix, ses tests, ses questions et ses dangers, puis le combat que le passage ouvre, avec les mêmes dés imposés. Nouvel exemple commenté : `scripts/scenarios/exemple_recit.gd`.
- Aides de jeu : fiche `HandoutDef` (id, titre, texte), un fichier par aide dans le dossier `handouts/` de sa campagne, listées par `CampaignDef.handouts` ; effet de passage « aide de jeu donnée » (`StoryEffect.Kind.GIVE_HANDOUT`, ajouté à la fin de l'énumération) ; `StoryRun.handouts`, sauvegardé avec la partie (format 7, pas encore publié : le fichier de référence `save-v7-1.10.0.json` est refait) ; `StoryCheck` signale une aide de jeu que la campagne ne liste pas. Panneau `HandoutsPanel` (`ui/`), partagé par le récit et le menu pause. Les journaux de la démo gagnent la ligne du registre trouvé.
- `SkillCheck` devient `StoryTest` (`rules/story/story_test.gd`), qui lance un test de compétence (`skill_check`) ou un jet de sauvegarde (`saving_throw`) ; `StoryEffect` gagne la sorte « jet de sauvegarde » (caractéristique, DD, dégâts et leur type, personnage exposé), et `StoryRun` le statut `SAVING`, `save`, `HazardResult` et la cause d'une défaite (`Defeat`). `StoryCheck` compte la défaite qu'un danger peut causer et vérifie les dégâts et le personnage d'un danger. Rien ne se sauvegarde au milieu des jets d'un danger, ni sur une défaite. Les journaux de la démo ne changent pas : elle monte tout droit.
- `Dice.state()` et `Dice.from_state()` : les dés du récit se sauvegardent par l'état de leur générateur, écrit en texte (un nombre JSON se relit en flottant et perdrait des chiffres). `StoryEffect` gagne trois sortes (repos long, gagner et payer des pièces), ajoutées à la fin de l'énumération ; `ChoiceDef.cost`, `MagicItemDef.dawn_recharge`, `LongRest` et `LongRestResult` (`rules/party/`). `StoryCheck` ne compte un choix que si la bourse le permet, et distingue deux situations par leur bourse. Le fichier de référence `save-v7-1.10.0.json` est refait (format 7 pas encore publié), et les journaux de la démo gagnent la ligne des pièces des gobelins.
- L'histoire des gobelins devient la première campagne, dans `data/campaigns/goblins/` (un passage par fichier). `StoryDef`, `StoryStep`, `DialogueDef` et `data/dialogues/` disparaissent ; le message de défaite passe dans `CampaignDef`, les répliques dans `PassageDef.lines`. `GameState` tient la partie du récit (`StoryRun`) et vérifie la campagne au démarrage (`StoryCheck`) ; un test vérifie chaque campagne de `data/campaigns/`. Les journaux de la démo sont réécrits : ils jouent la fouille et la montée, avec les mêmes combats.

- Passages et choix du récit, façon livre-jeu, encore sans écran. Fiches `CampaignDef` (le groupe, le premier passage, les passages), `PassageDef` (un par fichier : texte, illustration, effets à l'arrivée, choix ou combat avec un passage de victoire et un de défaite), `ChoiceDef` (un passage suivant, ou un test de compétence avec une suite de réussite et une d'échec, et le droit d'agir seul), `StoryCondition` (drapeau levé, drapeau baissé, objet porté ; un choix dont une condition manque est caché) et `StoryEffect` (drapeau, objet donné, repos court). `StoryRun` (`rules/story/`) joue une partie et s'écrit pour la sauvegarde ; `StoryCheck` vérifie qu'une campagne se termine toujours, et des parties automatiques le confirment sur une campagne d'essai (`tests/fixtures/campaign/`).
- Test de compétence hors combat, pour le récit de la 1.10.0 : `SkillCheck` (`rules/story/`) fait tenter une compétence à un personnage du groupe, avec le même jet qu'en combat (`D20Test`, désormais possible sans combattant) : bonus de la fiche, désavantage d'armure en Discrétion, avantage de l'aide d'un allié qui maîtrise la compétence, puis la Chance du Halfelin et l'Inspiration héroïque, qu'il demande lui-même. Un test joue les mêmes dés par le chemin du combat et par celui du récit, et compare le dé, le total, l'issue et l'Inspiration dépensée. Rien ne change encore à l'écran.

## [1.9.0] - 2026-12-16

Encre et lisibilité : le jeu change de visage sans changer de règles. Tout l'écran passe à l'encre, en deux tons au choix parmi cinq palettes, avec un plateau et des pions en pixel art 32×32. L'écran de combat est refait en deux colonnes autour du plateau, avec une carte de jet, des tours lisibles, un cartouche pour chaque combattant et un glossaire au survol. Les parties de démo des graines 42, 7 et 1234 sont identiques, ligne à ligne, à celles de la 1.8.6. Le fichier des options passe en version 2 ; celui de la 1.8 est relu par migration.

### Ajouté

- Glossaire au survol, en cascade : les mots des règles sont soulignés partout où ils apparaissent (fiche du personnage, bulle d'une ligne du menu, carte de jet, narration, aide, questions, journal, fiche d'un pion). Survolé un instant, un mot ouvre une bulle qui le définit ; les mots soulignés de la bulle ouvrent la suivante, à côté ; la chaîne se referme quand la souris s'en éloigne. Les cases de coût (A, B, R) et le déplacement ouvrent aussi leur définition. 83 mots au départ, définis d'après le glossaire des règles du SRD 5.2.1 : le tour, les jets, les PV et la mort, les termes du combat, les actions, les propriétés et les bottes d'armes, les capacités des personnages. La bulle d'une ligne du menu reste ouverte le temps d'y amener la souris. Une condition (À terre, Agrippé, Caché, Concentration) n'a plus qu'une définition, celle du glossaire, que reprend la fiche d'un pion.
- Tours lisibles : un bandeau en haut du plateau dit à qui c'est le tour (liseré bleu pour un allié, rouge pour un ennemi). Il s'efface pour un personnage du joueur, et reste pendant le tour d'un ennemi. Avant chaque action, l'ennemi annonce ce qu'il va faire (« Attaque Roublard (Arc court) », « Se déplace », « Se cacher »), et sa cible ou sa destination est entourée de rouge sur le plateau. Un ennemi caché agit sans qu'on sache quoi ni où. Une onde dorée s'élargit sous le pion de celui qui joue. En vitesse « Pas à pas », chaque annonce attend un clic ou Espace.
- Option « Palette » : les deux couleurs de l'écran au choix, appliquées aussitôt. Crème sur noir (par défaut), Ambre, Vert phosphore, Sépia, et Papier, de l'encre sombre sur un fond clair. Les infobulles, les listes déroulantes et la confirmation de l'écran titre suivent la palette ; le fondu entre deux écrans aussi, tramé dans ses deux couleurs au lieu de passer par le noir. Ces fenêtres sont aussi nettes : leur texte n'est plus lissé, il était flou.
- Carte de jet, à droite du plateau, à la place du bandeau « Dernier jet » : qui lance quoi, la difficulté en grand (CA ou DD) et ce qu'elle désigne, le d20 qui roule puis s'arrête (deux dés pour l'avantage ou le désavantage, celui qu'on écarte grisé), chaque part du bonus sur sa ligne (caractéristique, maîtrise, expertise), le total et un tampon : Touché, Raté, Critique, Réussi, Échec. Dessous, les dégâts, l'avantage et la Chance. Les jets des ennemis s'y affichent aussi. L'animation suit la vitesse des combats, ne retient pas le combat et se passe d'un clic.

### Modifié

- Écran de combat refait, en deux colonnes autour du plateau, sans rien dessous : une salle de 10 × 10 garde des cases de 64 px. À gauche, la fiche du personnage commandé, sur plusieurs lignes (PV, CA, budget du tour, déplacement, ressources, mains, effets), puis un menu de commandes par verbe : Attaquer, Capacités, Actions, Fin de tour. Chaque catégorie ouvre sa page à la place du menu, avec une ligne de retour (ou Échap) ; une catégorie sans ligne disparaît (Capacités pour le Roublard). Chaque ligne porte son icône, sa touche et la case de son coût (A action, B action bonus, R réaction), tramée une fois ce coût dépensé ; la fiche montre les mêmes cases. Les touches ne changent pas et marchent page fermée. Une question (réaction, jet à garder, Préparer) prend la place du menu. À droite : la carte de jet, puis la narration et l'aide du moment, puis la bulle de la ligne survolée. Le journal devient un tiroir (bouton Journal ou touche J). Le rappel des gestes ne s'affiche plus qu'au premier round.
- Les quatre réglages « Choix en combat » (Chance du Halfelin, Savage Attacker, attaque d'opportunité, Inspiration héroïque) deviennent un seul, valable pour tous les personnages : « me demander » (par défaut) ou « décider pour moi » (relancer le 1, garder le meilleur jet, frapper l'ennemi qui s'éloigne, relancer un échec grâce à l'Inspiration). « Jamais » disparaît, comme l'Inspiration proposée après chaque dé : elle l'est après un échec. Le fichier des options passe en version 2 ; l'ancien est relu par migration, et le jeu ne décide pour le joueur que si aucun de ses anciens choix ne demandait.
- Textes longs plus lisibles : les bulles, les fiches, la carte de jet, le journal, la narration, l'aide et le récit passent en Pixel Operator, une police pixel à vraies minuscules, avec un peu d'interligne. Silkscreen, en capitales, reste pour le texte court : boutons, noms, titres et mots en gras.
- Les couleurs deviennent des formes, puisque le rendu 1-bit ne garde que la clarté : la zone d'une attaque d'opportunité est cerclée de dents de scie, la portée en plus de Foncer de pointillés, et les cases pour se cacher portent le pictogramme Caché. Sur les pions, les effets en cours passent de lettres colorées à leurs pictogrammes, et la barre de PV n'a plus qu'une encre (sa longueur dit ce qui reste, son cadre la longueur pleine). Les pastilles d'initiative et le bandeau de tour reprennent l'anneau du camp (lisse pour un allié, dentelé pour un ennemi) ; les jets contre la mort d'un mourant sont des cases pleines (réussites) ou barrées (échecs). Un refus dans l'aide du moment commence par « ▼ ».
- Plateau et pions en 32×32 : le plateau passe sur un sol noir, avec un semis d'herbe, des arbres, des broussailles et des murets dessinés en 32 px. La grille se lit à des croix aux coins des cases. Les pions deviennent des personnages de 32 px (Guerrier, Roublard, Gobelin guerrier, Sbire gobelin), clairs sur le sol noir, affichés ×2 dans des cases de 64 px, comme les portraits des dialogues et les pastilles d'initiative. Le camp se lit à l'anneau sous les pieds, lisse pour un allié, dentelé pour un ennemi ; celui du pion qui joue s'épaissit, avec son onde. Une carte qui ne tient pas en cases de 64 px passe en cases de 32 px, pour que les pixels restent égaux : la carte des gobelins (12 × 8) dans une fenêtre de 1280×720.
- Cartouche des combattants, en deux niveaux. Au survol d'un pion ou d'une pastille d'initiative, la bulle montre la CA dans un bouclier, les PV (ou l'état, pour un monstre non étudié) avec leur barre, et un pictogramme par effet ; la chance de toucher s'y lit en grand. Au clic droit, la fiche devient une carte en deux colonnes : nom, type et taille, CA, PV, vitesse en cases et initiative, les six caractéristiques en grille avec leur sauvegarde (en négatif quand elle est maîtrisée), les effets ; à droite, les attaques avec l'icône de l'arme, puis les compétences, les traits et les ressources. Un monstre non étudié garde ses secrets : des « ? » dans la grille, le seul nom de ses armes.
- L'image du jeu remplit tout l'écran, sans bande et sans lissage, à raison d'un pixel du jeu par pixel de l'écran : rien ne s'agrandit pour l'instant (la taille de l'interface se réglera plus tard), le rendu 1-bit tramé de la 1.9.0 reste net. Les écrans se mettent en page à la taille de l'écran : en combat, les deux colonnes gardent leur largeur et le plateau prend le reste. Une fenêtre plus petite que 1280×720 garde cette taille.
- Le plateau s'ajuste à la carte : une carte qui ne tient pas dans sa place prend des cases plus petites, centrées, avec des pions à l'échelle. Entre les deux colonnes, les cartes de l'histoire des gobelins (12 × 8) passent à des cases de 53 px.
- Rendu 1-bit (premier volet de l'habillage) : tout l'écran passe en deux couleurs, encre crème sur fond noir, et les gris deviennent une trame. Le thème suit : panneaux et boutons dessinés d'un trait de 2 px, bouton survolé ou enfoncé en négatif (son icône comprise), bouton indisponible en pointillé. Le plateau garde ses tuiles en attendant ses nouveaux dessins.
- Polices pixel : Press Start 2P pour les titres, Silkscreen pour le reste, en capitales, nettes à toutes les tailles (multiples de 8 px). Pixelify Sans et les panneaux du UI Pack RPG Expansion quittent le jeu.
- Pastilles d'initiative : le nom en grand quand il tient, le score et l'état en petit.

### Technique

- Glossaire : une fiche `GlossaryEntryDef` par mot dans `data/glossary/` (nom, formes repérées dans les textes, définition). `Glossary` (`ui/`) pose les liens dans un texte, sans toucher au BBCode existant, la forme la plus longue d'abord ; l'autoload `GlossaryLayer` ouvre et ferme la chaîne de bulles. `LinkedLabel` remplace un `Label` par un texte lié. Des tests vérifient que chaque définition renvoie à d'autres mots du glossaire, qu'aucune forme n'appartient à deux mots et que chaque condition a sa fiche.
- Le détail d'un bonus de jet est une question posée aux règles (`BonusPart` ; `Combatant.attack_bonus_parts`, `CharacterDef.skill_bonus_parts` et `saving_throw_bonus_parts`) : le bonus en est la somme, un test le vérifie pour chaque fiche du jeu.
- Les parties de démo des graines 42, 7 et 1234 sont gardées par un test : il les joue dans un second Godot, sans écran, et compare toute leur sortie, ligne à ligne, aux journaux de référence écrits par la 1.8.6 (`tests/fixtures/demo_logs/`). C'est le garde-fou de la 1.9.0, qui refait l'écran sans toucher au jeu. `scripts/write_demo_logs.gd` les réécrit après un changement voulu des règles, de l'IA ou de l'histoire.
- `TokenView.side_mark` dessine la marque d'un camp pour le pion, la pastille d'initiative et le bandeau ; `BoardView.sawtooth` le cadre d'une case menacée. `EffectTexts` perd la lettre et la couleur de ses pastilles (le pictogramme vient d'`Icons.effect`), `TokenView.hp_color` disparaît. `Texts.warning` compose un avertissement.
- Décor : la planche `assets/tiles/board.png` (tuiles de 32 px tirées du 1-Bit Pack de Kenney, agrandies ×2 par Scale2x) remplace Tiny Town. Pions : trois packs CC0 de B77345-100 (1-Bit Doomsphere Charset, Doomland Kit, Doomhold Kit), couleurs inversées. `BoardView.fitted_cell_size` ne rend plus que 64 ou 32 px (une taille entière plus petite seulement si la carte ne tient pas en 32). Le muret prend une tuile horizontale ou verticale, sans bouts.
- Pièces du cartouche dans `ui/` : `ArmorShield` (bouclier de CA, qui ouvre la définition de la CA sur la carte), `HitPointsBar` (barre des PV, remplacée dans `BoardTooltip`), `Icons.effect` (planche `assets/icons/effects.png`, douze tuiles du 1-Bit Pack de Kenney). `CombatantSummary` (`scenes/combat/`) assemble la bulle courte. `HudTexts.combatant_sheet` cède la place à `sheet_attack`, `sheet_details`, `sheet_effect` et `sheet_down_line` ; `Texts.kind_line` nomme le type et la taille d'une créature. Le texte des dialogues prend la variante de thème `StoryLabel`, en Pixel Operator.
- Palettes : `Palette.SCREENS` (fond, encre) et `Palette.screen`, les noms dans `Texts.PALETTE_NAMES`. `ScreenFilter.apply_palette` règle le filtre et recolore les types du thème qui ne servent qu'aux fenêtres (`TooltipPanel`, `TooltipLabel`, `PopupMenu`, que le thème habille désormais) ; une fenêtre aux contrôles ordinaires prend `ScreenFilter.window_theme`, tout le thème recoloré. Les bulles dessinées dans l'écran passent du type `TooltipPanel` au type `Bubble`, pour garder le clair sur sombre que le filtre traduit. Le voile des fondus (`SceneRouter`) descend sous le filtre (layer 98), le glossaire d'un cran (97). Chaque fenêtre ouverte dessine ses textures sans lissage (`ScreenFilter._on_node_added`) : le réglage du projet ne vaut que pour la fenêtre principale. Réglage `display/palette`, dans la version 2 du fichier des options, encore inédite : pas de migration ; fichier de référence `tests/fixtures/settings/settings-1.9.0.cfg`.
- Banc de scénarios : `SCENARIO_RESOLUTION=2560x1440` ouvre la fenêtre à cette taille, et les captures montrent alors l'écran entier, image agrandie comprise.

## [1.8.6] - 2026-12-06

Sortie propre : les deux restes signalés à la fin de la 1.8.5. Le jeu ne change pas : les parties de démo des graines 42, 7 et 1234 sont identiques à celles de la 1.8.4, et les rejeux des enregistrements de référence disent les mêmes lignes qu'en 1.8.5.

### Corrigé

- Plus d'objets non libérés à la fermeture du jeu : c'étaient des sons encore tenus par le mélangeur audio. La pause qui précède la fermeture suivait l'accélération du mode démo (9 ms au lieu de 0,15 s à ×16) : elle dure maintenant en temps réel. Une fois la sortie demandée, plus aucun son n'est lancé : un rejeu illisible quittait pendant que le menu lançait sa musique. Le joueur n'était pas concerné : à vitesse normale, la pause suffisait déjà.

### Technique

- Les lignes `[démo]` de la console composées dans le contrôleur de combat et le menu (résumé du combat, verdict du rejeu, fin de la démo) passent, mot pour mot, dans une classe de textes, `DemoTexts`. Les deux lignes écrites par l'autoload `Autoplay` restent dans son script : un autoload ne cite pas `ui/` ; l'exception est écrite dans `AGENTS.md`.
- Le banc de scénarios quitte par `SceneRouter.quit_game`, comme le jeu, et `scripts/scenario.sh` ne tait plus les fuites signalées à la sortie.

## [1.8.5] - 2026-12-06

Rangement des responsabilités : après un audit du découpage du code, chaque règle et chaque composant de l'écran font leur travail à leur place. Le jeu ne change pas, hors du texte de trois bulles d'action : les parties de démo des graines 42, 7 et 1234 sont identiques à celles de la 1.8.4, les traces de dés et les enregistrements de référence passent sans être régénérés, et les formats de sauvegarde et d'enregistrement restent les mêmes.

### Corrigé

- Les bulles des actions lisent leurs valeurs dans les fiches : Second souffle (soins selon le niveau, utilisations, et celle que rend un repos court, au lieu de « deux utilisations par partie »), Se relever (la moitié de la vitesse du personnage) et Magie (charges, fléchettes, dégâts et portée de l'objet porté).

### Technique

- Scène de combat, chacun son travail : `EventPlayer` rejoue tous les événements, journal compris (début de tour, fin du combat, actions préparées), et signale au contrôleur ce qui change le déroulé ; `ActionBar.refresh` tient l'état des boutons de la barre, que `CombatHud` réglait ; l'arme de repli, les cases attaquables et « plus rien à faire » se lisent dans `PlayerOptions` ; l'arme choisie par chaque personnage est dans `CombatSession` ; le contrôleur est seul à écrire dans la partie (monstre étudié) ; `ActionBar` et `DecisionPrompt` règlent leurs propres boutons.
- Le réglage de l'Inspiration héroïque est un paramètre de `CombatState.create_party` : la scène n'écrit plus dans l'état du combat.
- Une seule fabrique de raccourci clavier, `KeyMap.shortcut`, pour le combat et le dialogue.
- Préparer : les règles disent ce qu'on peut préparer (`ReadyAction.available_responses`) et construisent les actions qui répondent au déclencheur (`ReadiedPlan.responses`, `move_to`, `release_magic`, `ReadyWindow.answers`) ; la scène ne fait plus que poser les questions. Agripper ou Pousser se lit d'un seul endroit (`UnarmedStrikeAction.mode_of`), les charges qu'on peut dépenser aussi (`MagicAction.max_charges`).
- Tests d20 et initiative hors de `CombatState`, en classes statiques comme le reste des règles : `D20Tests.roll` et `resume` (le jet, la Chance du Halfelin, l'Inspiration héroïque), `SavingThrows.roll`, `Initiative.roll` (tirage, égalités, Alert). `D20Test` et `SavingThrows` rejoignent `rules/combat/` : `rules/dice/` ne dépend plus de l'état d'un combat. La suite d'un test reçoit le test lui-même et lit sa réussite par `is_success()` au lieu de refaire le calcul à sept endroits.
- Une seule porte pour quitter le jeu, `SceneRouter.quit_game` : le bouton Quitter, la croix de la fenêtre, la fin de la démo et un rejeu impossible y passent, et le son est toujours libéré avant de quitter.
- Le message de l'écran de défaite est dans `data/story.tres` : il nomme les personnages et le lieu, c'est du contenu.
- Un objet trouvé dans l'histoire est reçu par le personnage (`PartyMember.receive`) ; `SaveManager.is_story_completed` remplace la lecture directe de la sauvegarde par le menu.
- Règles ramenées à leur classe : stabiliser un mourant (`HitPoints.stabilize`), retirer les effets d'un combattant parti ou mort (`Effects.remove_all_of`), les charges qu'on peut dépenser avec la baguette (`MagicAction.charges_reason_for`, pour Magie et la Magie préparée), l'action du tour prise par `_spend_action` dans l'attaque, l'interaction et Préparer.
- Tests rangés : `party_test.gd` ne garde que le groupe en combat, le personnage enregistré a sa suite (`party_member_test.gd`) ; une seule aide parcourt les fichiers du projet (`tests/helpers/project_files.gd`) au lieu de cinq copies ; le garde-fou d'architecture passe à la racine de `tests/`, et vérifie aussi que `rules/dice/` ne cite rien hors de son dossier et que le jeu ne quitte qu'à un seul endroit.
- Le contrôleur de combat ne relaie plus un signal que personne n'écoutait (`choice_made`).

## [1.8.4] - 2026-12-06

Tests et dette : la suite de tests se fie moins au hasard et passe par le chemin du jeu, le code suit partout la nomenclature, et la dette relevée par la revue de la 1.8.0 est réglée. Le jeu ne change pas : les parties de démo des graines 42, 7 et 1234 sont identiques à celles de la 1.8.3, et les formats de sauvegarde et d'enregistrement restent les mêmes.

### Technique

- Tests plus fiables : un dé truqué donné mais jamais lancé fait échouer le test ; les fichiers écrits dans `user://` portent le numéro du processus, pour que deux suites lancées en même temps ne se gênent plus ; les attentes de plusieurs secondes des tests de scène passent en temps accéléré.
- Tests ajoutés pour les règles que la couverture montrait jamais jouées ; les fiches d'objets des tests sont comparées champ par champ à celles du jeu ; les invariants jouent aussi la bande avec le groupe entier et vérifient le coût de chaque action ; les réglages de typage strict sont vérifiés.
- Sauvegardes de référence des formats 1, 2 et 4, écrites par la 1.0.0, la 1.2.0 et la 1.4.0 : chaque format connu se relit.
- Nomenclature appliquée au reste du code : `CharacterDef.monster`, prédicats en `is_` / `has_`, jets d'attaque, d'initiative et contre la mort rangés en `roll`, `bonus`, `total()`, variables `definition`, gestionnaires `_on_*`, nœuds et variables suffixés `Label` et `Button`. Le glossaire précise que `reason` dit aussi l'origine d'un événement.
- Le code du jeu qui ne servait qu'aux tests est retiré (`AttackResolver.resolve`, `Initiative.roll_order`, `Dice.roll_text`, `CombatState.create`…) : les tests passent par les fonctions du jeu.
- Constantes en double regroupées, code mort retiré, commentaires périmés corrigés, notions Godot expliquées (`StringName`, `match`).
- La frappe à mains nues est une fiche de contenu (`data/unarmed_strike.tres`) : son nom n'est plus écrit dans le code.
- `scripts/scenario.sh` est exécutable ; `scripts/lint.sh` retire les fins de ligne CRLF avec perl, comme sous macOS ; le test des outils lit chaque mention d'une version, et celle de Godot.
- CI : les sorties d'une étape passent par l'environnement, le jeton n'est plus gardé dans le dépôt cloné, et une nouvelle poussée sur une PR annule la vérification en cours.
- Documentation : historique du README, armure dans les règles implémentées, arborescence, `docs/architecture.md`, et deux lignes inexactes de la section 1.8.0 ci-dessous.

## [1.8.3] - 2026-12-06

Interface du combat : les défauts relevés par la revue de la 1.8.0 sont corrigés, et chaque question posée au joueur a son test de scène. Les règles ne changent pas : les parties de démo des graines 42, 7 et 1234 sont identiques à celles de la 1.8.2.

### Corrigé

- Espace ne répond plus à une question à la place du joueur (il choisissait l'option 1 ou « Oui », par exemple une attaque d'opportunité en mode Pas à pas). Aucun bouton de réponse ne prend le focus : on répond par un clic, 1, 2… ou O / N.
- Une autre action, la fin ou le début du tour quittent la visée en cours (Aider, Étudier, Influencer, Magie) : le clic suivant sur une case ne l'annule plus au lieu de déplacer, et les fléchettes visées ne restent plus au tour suivant.
- En visée de Projectile magique, les anneaux des cibles possibles ne s'effacent plus au survol de la barre d'actions.
- La fiche d'un combattant se ferme quand on joue une action et au début de chaque tour, au lieu de rester au milieu du plateau pendant le tour adverse.
- L'aperçu d'Étudier entoure les ennemis que l'action accepte.
- Les questions de la Chance du Halfelin et de Savage Attacker nomment la capacité qui les pose, sans la chercher par son identifiant.
- Un déplacement préparé vers une case hors de portée dit pourquoi il est refusé : la consigne reposée effaçait le message dans la même image.

### Technique

- Les aides de visée et de Stabiliser, et les petites phrases composées dans les scènes, rejoignent les classes de textes (`HudTexts`, `PromptTexts`, `Texts`).
- Les modes à mains nues ont une table d'identifiants explicite (`UnarmedStrikeAction.MODE_IDS`).
- Tests de scène pour chaque question : déclencheur d'une action préparée, case d'un déplacement préparé, fléchettes et choix préparés, Chance, Bousculer, égalité d'initiative, Influencer, et « Continuer » / « Nouvelle partie » du menu.
- `SceneRouter.on_open` remplace le vrai changement de scène dans les tests, au lieu d'une sous-classe qui redéfinissait une méthode privée.

## [1.8.2] - 2026-12-06

Moteur et règles : les écarts au SRD 5.2.1 trouvés par la revue de la 1.8.0 sont corrigés. Les parties de démo des graines 42 et 7 sont identiques à celles de la 1.8.1 ligne à ligne, hormis le texte de Savage Attacker ; celle de la graine 1234 change à partir du round 5, à cause de la Chance du Halfelin (voir plus bas).

### Corrigé

- Attaque d'opportunité : quand elle laissait une question ouverte (jet gardé de Savage Attacker, Inspiration sur les dégâts), le déplacement de la cible reprenait aussitôt ; il attend maintenant la réponse.
- Attaque d'opportunité automatique (IA, réglage « toujours ») : elle prend l'arme que la règle permet, au lieu de la première arme de corps à corps en main ; une réponse que les règles refusent est déclinée au lieu d'être jouée.
- Influencer préparé contre la créature dont c'est le tour : son tour s'arrête avec son départ, et le suivant commence normalement (il perdait son tour).
- Un déplacement interrompu par une réaction qui met une créature en travers cherche un autre chemin vers la même case, au lieu de traverser la créature ; sans chemin, il s'arrête sur la dernière case où il peut finir.
- Alert : chaque porteur reçoit sa question avant le premier tour (seul le premier l'était). Égalités d'initiative entre personnages : le joueur ordonne tout le groupe, puis chaque égalité suivante (seule la première était posée).
- Vex : l'avantage vaut pour chaque attaquant ; un second attaquant n'efface plus celui du premier.
- Objets : un objet d'un personnage reste le sien, même ramassé et relancé par un gobelin (le Roublard gagnait une dague à chaque aller-retour). Après une victoire, la baguette revient au Roublard avec les charges qui lui restent, au sol ou dans les mains d'un allié (elle revenait avec ses charges du début) ; détruite, elle ne revient pas.
- Magie : refusée avec un objet magique qu'on n'a pas (un enregistrement trafiqué pouvait la jouer).
- Chance du Halfelin : un seul dé est relancé (« you can reroll the die »), et la question n'est posée que si la relance peut changer le résultat. Dans la partie de démo de la graine 1234, un tir avec avantage [19, 1] ne relance plus le 1 : les dés suivants se décalent et la victoire vient au round 7.
- Great Weapon Fighting : l'arme doit être tenue à deux mains, l'autre main libre ; seuls ses dés profitent du style.
- Savage Attacker : le joueur garde le jet de son choix ; le journal et la description ne parlent plus du « meilleur » jet.
- Stabiliser : la chance affichée au survol compte l'avantage d'un allié qui aide le test de Médecine.

## [1.8.1] - 2026-12-06

Correctifs de sécurité et de robustesse trouvés par la revue complète de la 1.8.0. Le jeu se comporte comme en 1.8.0 : les parties de démo des graines 42, 7 et 1234 sont identiques ligne à ligne, et les rejeux de référence restent conformes.

### Ajouté

- Intégration continue : la couverture des tests est mesurée sur chaque PR et sur `main`, et publiée en artefact « couverture » (sans seuil, sans bloquer une PR).
- Publication : le binaire Linux exporté démarre une fois, sans erreur ni avertissement, avant d'être publié ; un tag dont le commit n'est pas dans l'historique de `main` ne publie rien.

### Sécurité

- Un fichier d'options (`user://settings.cfg`) piégé pouvait faire exécuter du code au démarrage : `ConfigFile` sait recréer un objet porteur d'un script. Le fichier n'est plus lu que s'il ne contient que des valeurs simples (nombres, booléens, chaînes) ; sinon les options par défaut s'appliquent.
- `scripts/coverage.sh` effaçait son dossier de travail sans vérifier ce qu'il contenait : avec `..` ou `~`, il effaçait le projet ou le dossier personnel. Il n'efface plus qu'un dossier vide ou qu'il a lui-même créé.

### Corrigé

- Espace pendant le tour adverse, alors qu'une action préparée attendait sa case ou ses cibles, bloquait le combat : la question restait ouverte sans pouvoir y répondre.
- Une sauvegarde, un enregistrement de combat ou les options écrits sur un disque plein remplaçaient le bon fichier par un fichier tronqué. L'ancien fichier reste maintenant en place, et l'écriture signale l'erreur.
- Un enregistrement de combat modifié à la main ne fait plus planter le rejeu (type d'un geste, munitions d'une arme qui n'en a pas, imbrication de réponses préparées), et un rejeu impossible à monter quitte avec le code 1 au lieu de tourner sans fin.
- Une sauvegarde ou un rejeu modifiés à la main sont ramenés à ce que le jeu permet : charges d'un objet magique bornées aux siennes, un seul exemplaire d'un objet trouvé qui ne se lance pas, aucun nombre au-delà de 2^53.
- `scripts/coverage.sh` perdait les mesures avec un dossier de travail donné en chemin relatif, et ne marchait pas sous macOS (`realpath -m`). La CI de couverture installe Python 3.14, que demande l'outil.

## [1.8.0] - 2026-12-05

Version socle : le contenu devient des entités qu'on ajoute en `.tres`, le code suit une seule nomenclature, les tests sont outillés. Le jeu se comporte comme en 1.7.3 : les parties de démo des graines 42, 7 et 1234 sont identiques ligne à ligne, et les dés sont lancés dans le même ordre. Suivi détaillé dans `docs/plan-socle-1.8.md` (jalons M0 à M10).

### Ajouté

- Objets en entités : `ItemDef`, dont héritent les armes (`WeaponDef`), les objets magiques (`MagicItemDef`, la baguette) et les sorts qu'ils lancent (`SpellDef`, Projectile magique) ; chaque objet porte son icône. Le groupe de l'histoire est décrit dans `data/story.tres`.
- Armure : pièce d'équipement (`ArmorDef`, `data/armor/`), qui donne la CA des personnages et le désavantage en Discrétion ; les monstres gardent la CA de leur bloc. Premiers écarts d'armure consignés dans `docs/rules-deviations.md` (maîtrise, Force requise, enfiler et retirer).
- Capacités en entités : `Feature` et ses scripts à paramètres, une fiche par capacité dans `data/features/` (nom, description, utilisations, récupération). Leur comportement passe par des accroches lues par le moteur (`Features`) : Great Weapon Fighting, Savage Attacker, Attaque sournoise, dégâts du Gobelin avec l'avantage, Nimble Escape, Discrétion naturelle, Chance du Halfelin, Alert.
- `CombatSetup` : le combat à jouer (rejeu, escarmouche, histoire, scène seule) se résout et se teste sans scène.
- Tests : traces des dés de combats complets, fichiers de référence 1.7.3, chaque code de refus de chaque action, `SceneRouter`, modes de visée de la scène de combat ; une suite de base pour les tests de règles ; 995 tests au total.
- Couverture des tests : `scripts/coverage.sh` (hqf-godot-coverage, outil externe lancé par uv, rien dans `addons/`) ; 88,4 % des lignes, 98,5 % pour `rules/`.
- `mise.toml` : versions d'uv et de gdtoolkit pour le poste de travail ; celle de gdtoolkit est vérifiée par un test (celle d'uv l'est depuis la 1.8.1).

### Modifié

- Sauvegarde v6 et enregistrement de combat v7 : les ressources des capacités se rangent par identifiant, les objets gardés dans `extra_items`. Les sauvegardes et enregistrements des versions précédentes se lisent toujours (migrations versionnées, fichiers de référence 1.7.1 et 1.7.3).
- Nomenclature écrite dans `AGENTS.md` et appliquée à tout le code : un mot par notion (glossaire dans `docs/architecture.md`), booléens sans préfixe, identité des actions (`ID`, `RECORD`), ordre des arguments, sérialisation `to_dict` / `from_dict`, événements nommés sujet puis participe passé, famille Ready / Readied.
- Couches vérifiées par un test : `data/` et `autoload/` ne citent pas la présentation. Le coût de chaque action et les calculs de règle sortent de la présentation pour `rules/` ; les règles ne composent aucune phrase.
- Décisions en suspens polymorphes : chaque fenêtre de décision dit comment la refuser, comment l'IA y répond et comment y répondre automatiquement.
- Scène de combat : un seul mode de visée (`CombatSession.mode`) ; textes des effets en une table d'entrées (`EffectTexts`) ; questions au joueur dans `PromptTexts` ; noms publics du contrôleur plus parlants.
- Règles : `Movement` est seul à écrire le déplacement restant du tour ; `AttackKind` passe à `Targeting` ; le suivi des tentatives d'Influencer passe à `InfluenceAction`.
- Fiche d'un combattant agrippé : « Vitesse 0 », comme pour un combattant à terre.
- Tests : plus aucun ne lit une propriété ou n'appelle une méthode par son nom ; chacun remet en place les autoloads qu'il change ; plus d'attente réelle de 3 s.

### Retiré

- Code mort : le signal `combat_finished`, jamais écouté, et des fonctions jamais appelées (dont `EscapeGrappleAction.success_chance`) ; le contrôle de ligne de vue de la frappe à mains nues (Frapper, Agripper, Pousser), qui ne pouvait jamais refuser.

## [1.7.3] - 2026-12-03

Version de solidité, suites de la revue de la 1.7.2 : le jeu se comporte exactement comme en 1.7.2. Suivi détaillé dans `docs/plan-1.7.3.md`.

### Modifié

- Publication : une release n'est exportée et publiée qu'une fois les tests et le lint verts, et seul le job de publication a le droit d'écrire.
- Intégration continue : Godot et ses modèles d'export sont vérifiés par leur somme SHA-512 (`.github/actions/setup-godot`) ; le démarrage du jeu échoue aussi sur un plantage muet.
- Règles : `Combatant.free_hands()` devient `hands_without_weapon()`, pour ne plus le confondre avec `Grappling.free_hands()` (qui compte aussi les créatures agrippées).
- Scène de combat : les lectures du joueur (tour, action d'un clic, gestes et cibles des boutons) sont rassemblées dans `PlayerOptions` ; les composants s'appellent par des références typées réglées dans `combat.tscn` au lieu de 31 Callables de `CombatSession`, et lisent la session directement au lieu de propriétés relais.
- Tests de la scène de combat : ils passent par `CombatController`, sa session et ses composants typés, sans lire de propriété privée par son nom ; un test vérifie qu'une scène chargée a toutes ses références.

### Ajouté

- Tests de compatibilité des enregistrements de combat : des fichiers écrits par la 1.7.1 (une entrée par sorte de choix, un combat complet) se relisent, se réécrivent à l'identique et se rejouent jusqu'au même résultat ; chaque action enregistrable a son lecteur.
- Tests : quitter la scène de combat pendant une question libère le combat ; la matrice `docs/srd-tests.md` ne cite que des tests existants ; `rules/` ne cite ni autoload ni classe de la présentation.

## [1.7.2] - 2026-12-01

Version de qualité : le jeu se comporte exactement comme en 1.7.1 (mêmes parties de démo, ligne à ligne), le code est rangé, outillé et documenté. Suivi détaillé dans `docs/plan-qualite-1.7.2.md`.

### Ajouté

- Licence MIT pour le code (`LICENSE`), politique de sécurité (`SECURITY.md`), formulaire de rapport de bug, modèle de PR, notes de release classées par label, Dependabot pour les actions GitHub.
- Ce journal des versions.
- Lint et formatage du GDScript (gdtoolkit : `scripts/lint.sh`, vérifié en CI).
- `docs/architecture.md` (organisation du code) et `docs/srd-tests.md` (chaque règle du SRD et ses tests).
- Tests : classes de règles sans test direct, actions de situation, mémoire libérée après un combat, outils de `scripts/` compilés ; 856 tests au total.

### Modifié

- Code mis en forme selon le guide de style officiel (lignes de 120 caractères, ordre des déclarations) ; accès non garantis par le type refusés à la compilation.
- Règles : `CombatState` découpé en classes de règles (`Movement`, `Stealth`, `Readying`, `Grappling`, `Effects`…), `rules/` rangé en sous-dossiers, chaque action s'écrit et se relit elle-même dans un enregistrement de combat (format inchangé).
- Scène de combat : le contrôleur découpé en six composants (`EventPlayer`, `ActionBar`, `ActionFlows`, `HoverPreview`, `DecisionPrompt`, `CombatHud`) qui partagent une `CombatSession` ; textes rangés par domaine (`LogTexts`, `HudTexts`, `PromptTexts`).
- Intégration continue : actions épinglées par SHA, droits en lecture seule, tests sur les PR, lint et absence de fuite mémoire obligatoires ; `main` protégée.

### Corrigé

- Fuites mémoire : chaque combat terminé, et un combat quitté en pleine question, restaient en mémoire (cycles de références entre l'état du combat et ses fonctions de suite).
- Le banc de scénarios ne compilait plus avec le typage strict.

## [1.7.1] - 2026-12-01

### Ajouté

- Préparer un sort : Magie devient une réponse de Préparer. Le sort part tout de suite (les charges sont dépensées) et se garde par Concentration jusqu'au début du prochain tour ; des dégâts demandent une sauvegarde de Constitution, tomber inconscient la brise.
- Vitesse des combats dans les options : Lente, Normale (par défaut, deux fois plus posée qu'avant), Rapide ou Pas à pas.

### Modifié

- Préparer regroupe les trois déplacements en une réponse « Se déplacer… ».

## [1.7.0] - 2026-12-01

### Ajouté

- Ramasser n'importe quelle arme : inventaire par combattant, maîtrise selon la catégorie de l'arme, Finesse et Lourde ; les armes gardées suivent le personnage d'un combat à l'autre.
- Aider un allié à un test de compétence maîtrisée ; compétences maîtrisées sur les fiches.
- Étudier un monstre (Arcanes DD 10) pour connaître sa fiche, ses PV exacts et ses attaques, pour toute la partie.
- Influencer un gobelin en sang ou le dernier debout, pour qu'il fuie (Intimidation) ou se rende (Persuasion).
- Action Magie et Baguette de projectiles magiques (7 charges), trouvée par le Roublard après l'embuscade.

### Modifié

- Préparer accepte aussi Étudier et Influencer.

### Retiré

- Option « PV ennemis exacts », remplacée par l'action Étudier.

### Corrigé

- Le volet Attaque montre une arme ramassée pendant le tour.
- Les mentions de l'ancienne case « Attaque létale » renvoient à l'option « Assommer ».

## [1.6.0] - 2026-11-30

### Ajouté

- Barre de commandes en bas de l'écran, avec une icône par action, option et arme ; actions en trois niveaux (courantes, de situation, dans un volet).
- Barre d'initiative avec une pastille par combattant (PV, état, jets contre la mort) et bandeau « Dernier jet ».
- Préparer en deux étapes dans la barre ; page d'aide sur les commandes.

### Corrigé

- Le son de clic ne se rebranche plus sur un bouton déplacé (erreur « already connected » à chaque combat).

## [1.5.0] - 2026-11-30

### Ajouté

- Choix du joueur réglables sur Demander, Toujours ou Jamais : Chance du Halfelin, Savage Attacker, Inspiration héroïque, arme de l'attaque d'opportunité, égalité d'initiative, dé de vie au repos court.
- Assommer plutôt que tuer, espace partagé, après-combat dans le journal.
- Objets en main et au sol : deux mains, interaction gratuite, action Utiliser, armes lancées qui restent au sol.
- Frappe à mains nues, Agripper et Pousser, jets de sauvegarde.
- Action Préparer, et les dons Skillful et Versatile de l'Humain.
- Banc de scénarios (`scripts/scenario.sh`) pour vérifier les jalons dans la vraie scène.

## [1.4.0] - 2026-11-28

### Ajouté

- Terrain difficile (broussailles) et chemins pondérés.
- Bulle au survol (ennemi, allié, décor), fiche au clic droit, vue tactique (Alt).
- Panneau d'actions rangé par coût, avec aperçu sur le plateau.
- Ramper quand on est à terre.

## [1.3.0] - 2026-11-28

### Ajouté

- Un groupe de deux personnages : le Guerrier et Tobin, Roublard halfelin (Attaque sournoise, Vex, Chance, Alert, attaque de la main libre).
- Une bande de gobelins (guerrier et sbires) et une IA de groupe.
- Abri partiel derrière un muret ou une créature.
- Action Aider : distraire un ennemi ou stabiliser un allié mourant.
- Histoire : embuscade, repos court, la bande ; sauvegarde v4.
- Règles de MJ pour trouver un ennemi caché (vue dégagée, Perception passive, heurt).

## [1.2.0] - 2026-11-25

### Ajouté

- Mode démo : parties automatiques et déterministes à partir d'une graine.
- Simulateur de combat, combats de référence et invariants vérifiés sur 300 combats.
- Enregistrement et rejeu de chaque combat.
- Publication automatique des exports Windows et Linux à chaque tag de version.

## [1.1.0] - 2026-11-24

### Ajouté

- Guerrier niveau 1 complet (Great Weapon Fighting, Second Wind, Weapon Mastery, Savage Attacker, Inspiration héroïque) et Gobelin complet (arc court, Nimble Escape, se cacher).
- Économie d'action, attaques d'opportunité, avantage et désavantage, ligne de vue ; jets contre la mort.
- Prévisions, textes flottants, journal à deux niveaux ; graphismes, police, musiques et bruitages libres.
- Intégration continue et export Windows.

## [1.0.0] - 2026-11-23

### Ajouté

- Première version jouable : écran titre, menu, intro, combat Guerrier contre Gobelin, outro, options, sauvegarde et crédits.

[Non publié]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.15.1...HEAD
[1.15.1]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.15.0...v1.15.1
[1.15.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.14.0...v1.15.0
[1.14.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.13.1...v1.14.0
[1.13.1]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.13.0...v1.13.1
[1.13.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.12.0...v1.13.0
[1.12.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.11.0...v1.12.0
[1.11.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.10.0...v1.11.0
[1.10.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.9.0...v1.10.0
[1.9.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.6...v1.9.0
[1.8.6]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.5...v1.8.6
[1.8.5]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.4...v1.8.5
[1.8.4]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.3...v1.8.4
[1.8.3]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.2...v1.8.3
[1.8.2]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.1...v1.8.2
[1.8.1]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.8.0...v1.8.1
[1.8.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.3...v1.8.0
[1.7.3]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.2...v1.7.3
[1.7.2]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.1...v1.7.2
[1.7.1]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.5.0...v1.6.0
[1.5.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/jonathan-sousa/tactical-srd/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/jonathan-sousa/tactical-srd/releases/tag/v1.2.0
