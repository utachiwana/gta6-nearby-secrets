#!/bin/sh
# Copies VISE's UI kit (MIT License) into scripts/lib/nearby_secrets, where it cannot clash with another version of it, and
# changes it as tools/ui.pl says.
#   VISE_SRC=/path/to/VISE tools/ui.sh        # a checkout at tag v0.9.1
set -e
: "${VISE_SRC:?set VISE_SRC to a VISE v0.9.1 checkout}"
here=$(cd "$(dirname "$0")" && pwd)
to=$(cd "$here/../scripts/lib/nearby_secrets" && pwd)
cp "$VISE_SRC"/scripts/lib/ui_kit*.luau "$VISE_SRC/scripts/lib/ui_kit_atlas.png" "$to/"
cd "$to"
perl "$here/ui.pl" ui_kit*.luau
