#!/usr/bin/env bash
# Joue des scénarios de vérification dans la vraie scène de combat ou dans
# l'écran du récit, avec une fenêtre de 1280×720 (voir
# scripts/scenario_runner.gd).
#
# Usage : GODOT_BIN=/chemin/vers/godot scripts/scenario.sh scenario.gd [...]
# Captures (.png), journal du combat et dés tirés (journal.txt) et sortie
# (run.log) vont dans <dossier du scénario>/out/<nom du scénario>/, ou dans
# $SCENARIO_OUT/<nom> si cette variable est définie.
# Sort avec 1 si une vérification d'un scénario échoue.
#
# SCENARIO_RESOLUTION=2560x1440 ouvre la fenêtre à cette taille (1280x720 par
# défaut) : les captures montrent alors l'écran entier, image agrandie
# comprise. Sans écran physique, l'écran virtuel doit avoir la même taille :
#   xvfb-run -a -s "-screen 0 2560x1440x24" scripts/scenario.sh ...
set -uo pipefail

if [ -z "${GODOT_BIN:-}" ]; then
	echo "Définir GODOT_BIN avec le chemin de l'exécutable Godot 4.7." >&2
	exit 1
fi
if [ $# -eq 0 ]; then
	echo "Usage : scripts/scenario.sh scenario.gd [...]" >&2
	exit 1
fi

project="$(cd "$(dirname "$0")/.." && pwd)"

# Chemin absolu lisible par Godot (sous Windows : C:/..., pas /c/...).
native() {
	if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi
}

status=0
for scenario in "$@"; do
	file="$(cd "$(dirname "$scenario")" && pwd)/$(basename "$scenario")"
	name="$(basename "$scenario" .gd)"
	out="${SCENARIO_OUT:-$(dirname "$file")/out}/$name"
	rm -rf "$out"
	mkdir -p "$out"
	# Godot n'importe pas un dossier qui contient un .gdignore : les captures
	# ne deviennent pas des ressources du projet.
	touch "$(dirname "$out")/.gdignore"
	echo "### $name"
	SCENARIO="$(native "$file")" OUT="$(native "$out")" \
		"$GODOT_BIN" --path "$project" --resolution "${SCENARIO_RESOLUTION:-1280x720}" -s res://scripts/scenario_runner.gd > "$out/run.log" 2>&1
	code=$?
	grep -E "^(ok|ÉCHEC|capture|===|SCRIPT ERROR|ERROR|WARNING)" "$out/run.log" || true
	if [ $code -ne 0 ]; then
		status=1
	fi
done
exit $status
