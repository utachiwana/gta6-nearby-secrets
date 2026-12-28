#!/bin/bash
# or.sh "<shell command>": runs it in the build image with the game (read-only) at /g, OpenRage at /or, this work folder at /w
# and a fast volume at /v. Set GAME, OPENRAGE and WORK first.
: "${GAME:?folder of the game}" "${OPENRAGE:?unpacked openrage release for Linux}" "${WORK:?an empty work folder}"
MSYS_NO_PATHCONV=1 docker run --rm --network none -v "$OPENRAGE:/or:ro" -v "$GAME:/g:ro" -v "$WORK/cfg:/root" -v "$WORK:/w" \
  -v gta6-tips-work:/v -w /w lws-build:1 sh -c "PATH=\$PATH:/or/bin; $1"
