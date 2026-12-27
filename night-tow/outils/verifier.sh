#!/bin/sh
# Vérifie les types contre l'API Roblox, lance les tests, et génère NightTow.rbxlx.
# Il faut : rojo, luau-lsp, lune dans le PATH, et DEFS = le fichier globalTypes.d.luau de luau-lsp.
set -e
cd "$(dirname "$0")/.."
rojo sourcemap default.project.json -o sourcemap.json --include-non-scripts
luau-lsp analyze --sourcemap sourcemap.json --defs "$DEFS" --base-luaurc .luaurc src
if command -v lune >/dev/null; then for t in tests/*.luau; do lune run "$t"; done; fi
rojo build default.project.json -o NightTow.rbxlx
wc -l $(find src -name '*.luau') | sort -n | tail -4
