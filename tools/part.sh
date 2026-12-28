#!/bin/sh
# part.sh <list file> <out dir>: extracts raw bodies of each nested archive in the list
N="--names /or/share/openrage/gta6_names --keys /w/keys.snap --exe /g/game_scarlett_master.exe"
while read p; do d="$2/$(echo $p | sed 's#levels/americas/##')"; mkdir -p "$d"; openrage-cli rpf9 extract /g/levels.rpf "$d" "$p" $N >/dev/null 2>"$d.err" && rm -f "$d.err"; done < "$1"
