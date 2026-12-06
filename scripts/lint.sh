#!/usr/bin/env bash
# Vérifie le formatage (gdformat --check) et le lint (gdlint) de tout le
# GDScript du projet, hors addons/. Outils : gdtoolkit, en version figée
# (même version qu'en CI).
#
# Usage : scripts/lint.sh          vérifie
#         scripts/lint.sh --fix    reformate d'abord, puis vérifie
#
# Installation : `mise install` (mise.toml), ou pip install "gdtoolkit==4.5.0"
set -euo pipefail

cd "$(dirname "$0")/.."

GDTOOLKIT_VERSION="4.5.0"
if ! command -v gdlint > /dev/null || ! command -v gdformat > /dev/null; then
	echo "gdtoolkit introuvable : mise install, ou pip install \"gdtoolkit==$GDTOOLKIT_VERSION\"" >&2
	exit 1
fi
if ! gdlint --version | grep -q "$GDTOOLKIT_VERSION"; then
	echo "Attention : gdtoolkit $GDTOOLKIT_VERSION attendu, trouvé « $(gdlint --version) »." >&2
fi

# Dossiers de code du projet (les tests sont lintés à part, avec leur
# propre configuration, tests/gdlintrc).
SOURCES=(autoload data rules scenes scripts ui)

if [ "${1:-}" = "--fix" ]; then
	gdformat "${SOURCES[@]}" tests
	# Sous Windows, gdformat réécrit en CRLF : retour aux fins de ligne LF
	# du projet (.gitattributes, .editorconfig). perl plutôt que `sed -i`,
	# dont la syntaxe diffère sous macOS (sans fichier, xargs lance perl sur
	# une entrée vide, qui ne fait rien).
	git ls-files -z -m -- '*.gd' | xargs -0 perl -pi -e 's/\r$//'
fi

status=0
gdformat --check "${SOURCES[@]}" tests || status=1
gdlint "${SOURCES[@]}" || status=1
(cd tests && gdlint .) || status=1
exit $status
