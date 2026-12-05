# Sécurité

Seule la dernière version publiée (voir les Releases) reçoit des correctifs.

Pour signaler une faille, n'ouvrez pas d'issue publique : utilisez le signalement privé de GitHub, onglet **Security**, bouton **Report a vulnerability**. Décrivez la version, le système, les étapes pour reproduire et, si possible, le fichier concerné (sauvegarde `user://save_1.json`, options `user://settings.cfg` ou enregistrement de combat).

Le jeu ne se connecte à aucun service en ligne. Les points sensibles sont les fichiers qu'il lit dans `user://` : la sauvegarde, les options et les enregistrements de combat. Le jeu ne charge jamais de Resource Godot depuis ce dossier.

- La sauvegarde et les enregistrements de combat sont du JSON, validé champ par champ. Le JSON ne sait décrire que des nombres, des chaînes, des listes et des dictionnaires.
- Les options (`settings.cfg`) sont lues par le `ConfigFile` de Godot, qui sait recréer un objet, script compris, à partir de son texte. Avant la 1.8.1, un fichier d'options piégé pouvait donc exécuter du code au démarrage du jeu. Depuis la 1.8.1, le texte n'est confié à `ConfigFile` que si chaque ligne est une section, un commentaire ou une valeur simple (nombre, booléen, chaîne) ; sinon le fichier entier est ignoré.
