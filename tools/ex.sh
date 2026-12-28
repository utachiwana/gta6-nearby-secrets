#!/bin/sh
N="--names /or/share/openrage/gta6_names --keys /w/keys.snap --exe /g/game_scarlett_master.exe"
while read p; do openrage-cli rpf9 export /g/levels.rpf --out /w/out/x --under "levels.rpf/$p" --as open --overwrite $N >/dev/null 2>&1; done < "$1"
