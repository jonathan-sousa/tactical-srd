# Maquettes de référence de la 1.9.0

Direction retenue par le commanditaire sur la planche d'essai de E1 (7 décembre 2026) : le 1-bit tramé façon World of Horror, en plus crayonné que net. Ces deux images servent de référence aux jalons E2 à E6 ; elles ne sont pas des images du jeu.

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
