#!/usr/bin/env bash
# Couverture des lignes de GDScript par la suite gdUnit4, avec
# hqf-godot-coverage (commande gdcov) : un outil Python externe, lancé par
# uvx, en version figée. Rien n'est installé dans addons/.
#
# gdcov copie le projet dans un dossier de travail et y ajoute une sonde sur
# chaque ligne de code (hors addons/, tests/ et les outils de scripts/,
# que les tests ne lancent pas) ; la suite gdUnit4 tourne
# sur cette copie, puis gdcov écrit le rapport : summary.txt (résumé par
# dossier), coverage.json, html/ (une page par fichier, lignes non
# couvertes en rouge). Pas de seuil : c'est une mesure, pas un check.
#
# Usage : GODOT_BIN=/chemin/vers/godot scripts/coverage.sh [dossier de travail]
# Par défaut, le dossier de travail est hors du dépôt (gdcov y copie le
# projet) : ${TMPDIR:-/tmp}/tactical-srd-coverage.
#
# Installation : uv (mise install, voir mise.toml).
set -euo pipefail

cd "$(dirname "$0")/.."

# hqf-godot-coverage, https://github.com/olivierpons/hqf-godot-coverage
# (licence MIT) : commit figé, comme une version.
GDCOV_COMMIT="9e6f5ee732de17a8671ef2b158351fb36ba3affc"

if [ -z "${GODOT_BIN:-}" ]; then
	echo "Définir GODOT_BIN avec le chemin de l'exécutable Godot 4.7." >&2
	exit 1
fi
if ! command -v uvx > /dev/null; then
	echo "uv introuvable : mise install (mise.toml)." >&2
	exit 1
fi

# Dossier de travail en chemin absolu : la suite tourne depuis la copie, et
# GDCOV_OUT doit y désigner le même dossier. Son dossier parent est créé au
# besoin ; `cd … && pwd -P` plutôt que `realpath -m`, absent de macOS.
out="${1:-${TMPDIR:-/tmp}/tactical-srd-coverage}"
if [ -d "$out" ]; then
	out="$(cd "$out" && pwd -P)"
else
	mkdir -p "$(dirname "$out")"
	out="$(cd "$(dirname "$out")" && pwd -P)/$(basename "$out")"
fi
project="$(pwd -P)"
case "$out/" in
"$project/"*)
	echo "Le dossier de travail doit être hors du projet : gdcov y copie le projet." >&2
	exit 1
	;;
esac
# Le dossier est effacé à chaque mesure : seulement s'il est vide ou si ce
# script l'a créé (il y laisse un marqueur). Un dossier existant d'autre
# chose (.., ~, un dossier qui contient le projet) n'est jamais effacé.
marker="$out/.tactical-srd-coverage"
if [ -d "$out" ] && [ -n "$(ls -A "$out")" ] && [ ! -f "$marker" ]; then
	echo "$out existe et n'a pas été créé par ce script : choisir un dossier vide ou absent." >&2
	exit 1
fi

gdcov() {
	uvx --from "git+https://github.com/olivierpons/hqf-godot-coverage@$GDCOV_COMMIT" gdcov "$@"
}

rm -rf "$out"
mkdir -p "$out"
touch "$marker"
gdcov instrument -p . -o "$out" -e 'addons/*' -e 'tests/*' -e 'scripts/*'
touch "$marker"

# La suite tourne sur la copie instrumentée ; à la fermeture, les sondes
# écrivent leurs compteurs dans GDCOV_OUT. Le rapport s'écrit même si un
# test échoue, et le code de sortie reste celui des tests.
mkdir -p "$out/hits"
status=0
(cd "$out/project" && GDCOV_OUT="$out/hits" scripts/test.sh) || status=$?

gdcov report -p . -o "$out"
cat "$out/summary.txt"
echo "Rapport : $out/html/index.html"
exit "$status"
