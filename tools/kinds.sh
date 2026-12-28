N="--names /or/share/openrage/gta6_names --keys /w/keys.snap --exe /g/game_scarlett_master.exe"
xargs -P 8 -I{} sh -c "openrage-cli rpf9 list /g/levels.rpf {} $N 2>/dev/null | awk 'NR>1{print \"{}\",\$2,\$4,\$5,\$NF}'" < /w/i.txt > /v/kinds.txt; awk '{print $3,$4}' /v/kinds.txt | sort | uniq -c; cp /v/kinds.txt /w/
