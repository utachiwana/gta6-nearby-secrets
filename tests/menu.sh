#!/bin/sh
# His menu with the real UI kit: walks through it as with a pad, checks that the highlight goes where the pad says, and
# writes frames as lists of sprites (tests/frames.ps1 turns them into pictures).
#   tests/menu.sh <folder with luau> <output folder>
set -e
out=$2; mkdir -p "$out"; cd "$(dirname "$0")/.."
{
  echo 'local MODULES, LOADED = {}, {} local vise: any = nil local function require(name) if LOADED[name] == nil then LOADED[name] = MODULES[name]() end return LOADED[name] end'
  for f in scripts/lib/nearby_secrets/*.luau; do m=$(basename "$f" .luau)
    case $m in places | config) ;; *) echo "MODULES[\"nearby_secrets/$m\"] = function()"; sed 's/^export type/type/' "$f"; echo; echo end ;; esac; done
  cat tests/menu.luau
} > "$out/menu_all.luau"
"$1/luau" "$out/menu_all.luau" > "$out/menu.txt" || { tail -5 "$out/menu.txt"; exit 1; }
grep -v '^@\|^S ' "$out/menu.txt" || true
