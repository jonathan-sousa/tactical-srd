#!/usr/bin/env python3
"""Client du pont des testeurs : envoie une commande au jeu lancé avec `--qa`
et affiche sa réponse (une ligne de JSON).

    python3 qa.py screenshot
    python3 qa.py screen
    python3 qa.py click 640 360
    python3 qa.py key Enter

Le port se choisit avec la variable QA_PORT (47800 par défaut). Python 3
seul, sans dépendance.
"""
import os
import socket
import sys

HOST = "127.0.0.1"
PORT = int(os.environ.get("QA_PORT", "47800"))
# Un geste de souris prend quelques images : une seconde suffit large.
TIMEOUT = 30.0


def send(command: str) -> str:
    with socket.create_connection((HOST, PORT), timeout=TIMEOUT) as connection:
        connection.sendall((command + "\n").encode("utf-8"))
        answer = b""
        while not answer.endswith(b"\n"):
            chunk = connection.recv(65536)
            if not chunk:
                break
            answer += chunk
    return answer.decode("utf-8").strip()


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    try:
        print(send(" ".join(sys.argv[1:])))
    except OSError as error:
        print(f'{{"ok": false, "error": "pas de jeu sur le port {PORT} : {error}"}}')
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
