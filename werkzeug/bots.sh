#!/bin/bash
# Drei Testspiele zugleich fuer die Schwierigkeit: STUFE=6 ZEIT=110 bots.sh (STUFE = Nummer in Levels.LIST)
. "$(dirname "$0")/umgebung.sh"
b(){ n=$1; shift; timeout ${ZEIT:-100} $G --headless --path oathlight -- --test $S/bilder --bot --level ${STUFE:-5} "$@" > $S/bot_$n.txt 2>&1; }; export -f b
printf '%s\n' 'j1 --spur' 'j2 --feuer --spur' 'j3 --feuer --spur' | xargs -P 3 -I{} bash -c 'b {}'
grep -h "einfach\|Rechenz\|SCRIPT ERR" $S/bot_j?.txt
