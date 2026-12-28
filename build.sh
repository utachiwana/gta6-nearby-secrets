#!/bin/sh
# Builds dist/nearby-secrets.asi and dist/messages_test.exe (both Windows x64) with mingw-w64, and runs the test on Windows.
#
#   VISE_SRC=/path/to/VISE ./build.sh            # needs x86_64-w64-mingw32-g++-posix on PATH
#   VISE_SRC=/path/to/VISE ./build.sh --docker   # same, inside the image from docker/Dockerfile
#   CXX=g++ VISE_SRC=... ./build.sh              # with w64devkit on Windows, its bin folder on PATH
#
# VISE_SRC is a checkout of https://github.com/letilav0/VISE at tag v0.9.1 (only the headers are used).
set -e
abspath() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }
here=$(abspath "$(dirname "$0")")
: "${VISE_SRC:?set VISE_SRC to a VISE v0.9.1 checkout}"
VISE_SRC=$(abspath "$VISE_SRC")
mkdir -p "$here/dist"
steps='set -e; X="${CXX:-x86_64-w64-mingw32-g++-posix} -std=c++20 -O2 -Wall -Wextra -Wno-missing-field-initializers -Wno-cast-function-type -static -static-libgcc -static-libstdc++ -s -Wl,--no-insert-timestamp"
$X -o "$ROOT/dist/messages_test.exe" "$ROOT/tests/messages_test.cpp" & a=$!
$X -I"$SDK" -shared -o "$ROOT/dist/nearby-secrets.asi" "$ROOT/src/plugin.cpp" & b=$!
wait $a; wait $b'
if [ "$1" = "--docker" ]; then
  docker image inspect lws-build:1 >/dev/null 2>&1 || docker build -q -t lws-build:1 "$here/docker" >/dev/null
  MSYS_NO_PATHCONV=1 docker run --rm -v "$here:/p" -v "$VISE_SRC/sdk/include:/sdk:ro" lws-build:1 sh -c "ROOT=/p SDK=/sdk; $steps"
else
  ROOT="$here" SDK="$VISE_SRC/sdk/include"
  eval "$steps"
fi
case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) "$here/dist/messages_test.exe" ;; *) echo "run dist/messages_test.exe on Windows" ;; esac
echo "built dist/nearby-secrets.asi"
