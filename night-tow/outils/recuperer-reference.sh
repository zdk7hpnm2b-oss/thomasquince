#!/bin/sh
# Recrée le dossier reference/ (tes deux anciens jeux) à partir des autres branches de ce dépôt.
# Ce dossier n'est pas enregistré dans la branche : les jeux y sont déjà, ailleurs.
set -e
cd "$(git rev-parse --show-toplevel)"
prendre() { # branche, fichier, nom
	git fetch -q --depth=1 origin "$1"
	mkdir -p reference
	git show "FETCH_HEAD:$2" > "reference/$3.rbxlx"
	python3 -I night-tow/outils/extraire_scripts.py "reference/$3.rbxlx" "reference/src/$3"
}
rm -rf reference/src
prendre claude/keen-meitner-7t3rd1 mall-drift/GoldenMallDrift.rbxlx GoldenMallDrift-v36
prendre claude/charming-dijkstra-45oksh roblox-lavage/LavageDomicile.rbxlx LavageDomicile-v33
