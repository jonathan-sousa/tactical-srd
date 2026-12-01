# Sécurité

Seule la dernière version publiée (voir les Releases) reçoit des correctifs.

Pour signaler une faille, n'ouvrez pas d'issue publique : utilisez le signalement privé de GitHub, onglet **Security**, bouton **Report a vulnerability**. Décrivez la version, le système, les étapes pour reproduire et, si possible, le fichier concerné (sauvegarde `user://save_1.json`, options `user://settings.cfg` ou enregistrement de combat).

Le jeu ne se connecte à aucun service en ligne. Les points sensibles sont les fichiers qu'il lit dans `user://` : la sauvegarde, les options et les enregistrements de combat sont du JSON ou du texte validé champ par champ, et le jeu ne charge jamais de Resource Godot depuis ce dossier.
