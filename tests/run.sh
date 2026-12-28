#!/bin/sh
# Runs the mod against a stand-in for the game, without the game.
# Usage: tests/run.sh <folder with luau.exe or luau> (https://github.com/luau-lang/luau/releases)
set -e
cd "$(dirname "$0")/.."
out=$(mktemp -d)
{
  cat tests/fake_game.luau
  echo 'local os = nil local MODULES = {} local LOADED = {} local function require(name) if LOADED[name] == nil then LOADED[name] = KIT[name] or MODULES[name]() end return LOADED[name] end'
  for m in config words places menu; do
    echo "MODULES[\"nearby_secrets/$m\"] = function()"; cat "scripts/lib/nearby_secrets/$m.luau"; echo; echo end
  done
  true
  echo 'local N_ = {'; sed -n '/^local N = {/,/^}/p' scripts/nearby_secrets.luau | sed '1d'
  echo 'local function load_mod()'; cat scripts/nearby_secrets.luau; echo end
  sed 's/^local fresh$/local fresh = load_mod/' tests/tests.luau
} > "$out/all.luau"
"$1/luau" "$out/all.luau"
