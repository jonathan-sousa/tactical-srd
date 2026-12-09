# Maquettes de référence de la 1.9.0

Direction retenue par le commanditaire sur la planche d'essai de E1 (7 décembre 2026) : le 1-bit tramé façon World of Horror, en plus crayonné que net. Ces deux images servent de référence aux jalons E2 à E6 ; elles ne sont pas des images du jeu.

Revu le 8 décembre 2026 (E1 bis) : le trait crayonné est abandonné pour du pixel art 1-bit net, en 32×32 (voir la fin de ce fichier). La mise en page, les deux couleurs, la trame, les polices et les formes ci-dessous restent valables.

- `combat.png` : un tour de Tobin contre la bande de gobelins.
- `recit.png` : la première scène de *Mort à Freeport*, les quais.

Elles ont été dessinées en SVG et rendues par Godot (traits, polices, puis tramage), hors du dépôt. Les illustrations et les pions y sont provisoires : ils montrent le rendu, pas le dessin final.

## Ce qu'elles fixent

- Deux couleurs seulement, encre claire sur fond sombre ; tout gris devient une trame de Bayer 4×4. Le même filtre donne leur grain aux illustrations.
- Le trait crayonné : chaque trait passe deux fois, tremble et dépasse ; les cercles ne se referment pas ; les hachures sont irrégulières ; le fond a son grain.
- L'image se calcule à 1280×720 et s'agrandit sans lissage (×2 en 1440p, ×3 en 4K).
- Polices pixel : Press Start 2P pour les titres, Silkscreen pour le texte (OFL), à leur taille native ou à son double.
- Combat : bandeau du tour en haut ; ordre du tour à gauche, une main désigne celui qui joue ; plateau au centre ; carte de jet à droite (la difficulté en grand, le d20, chaque bonus sur sa ligne, le total, un tampon) ; une ligne de narration sous le plateau ; en bas, la fiche du personnage actif et ses commandes.
- Les coûts se lisent par des formes, plus par des couleurs : rond pour l'action, losange pour l'action bonus, triangle pour la réaction ; une forme barrée est dépensée, un bouton hachuré est épuisé.
- Alliés dans un cercle, ennemis dans un contour dentelé ; l'intention d'un ennemi s'écrit sous son pion avant qu'il joue.
- Récit : l'illustration à gauche, la page à droite ; un test s'affiche comme une petite carte de jet ; chaque choix dit son test, sa difficulté et qui le tente ; le groupe et la bourse restent visibles.

## E1 bis : pixel art 32×32 (8 décembre 2026)

Seconde planche, rendue dans la vraie scène de combat par un scénario jetable, avec des packs libres et un filtre de trame écrit pour l'occasion. Retenu : deux couleurs, trame de Bayer à points de 2 px, pions en 32×32 affichés ×2.

- `combat-32px.png` : le tir du Roublard ; pions des packs CC0 « 1-Bit Doom… » de B77345-100 (OpenGameArt), décor provisoire en 12×12 (Urizen OneBit de vurmux, CC0) ; interface actuelle passée au filtre, pas encore redessinée.
- `recit-trame.png` : une page de récit maquettée, avec une illustration de Howard Pyle (*Howard Pyle's Book of Pirates*, domaine public, Project Gutenberg n° 26862) tramée par le même filtre.

## Écran de combat en deux colonnes (9 décembre 2026)

Maquettes de l'étude `docs/conception-combat.md`, rendues sur le vrai combat par un scénario jetable ; la colonne de gauche y est écrite à la main.

- `colonnes-menu.png` : fiche du personnage sur plusieurs lignes et menu par verbe, après une action dépensée.
- `colonnes-sorts.png` : une sous-liste ouverte à la place du menu, les sorts par niveau avec leurs emplacements.
- `colonnes-actions.png` : une action prenable par deux coûts (la Ruse du Roublard).

Elles révisent une ligne de « Ce qu'elles fixent » : les commandes quittent le bas de l'écran pour la colonne de gauche, la carte de jet et la narration occupent celle de droite.
