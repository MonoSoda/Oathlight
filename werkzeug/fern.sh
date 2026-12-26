#!/bin/bash
# fern.sh [Dreiecke] : einfache Fassung der Trupps fuer den Blick von weit oben neu rechnen. Nach jedem figuren.sh fuer eine Truppe noetig
. "$(dirname "$0")/umgebung.sh"; D=$(mktemp -d); P=$R/werkzeug/figuren
timeout 60 "$G" --headless --path "$P" -s res://fern.gd -- raus "$D" 2>&1 | grep -E "SCRIPT|ERROR:"
python3 "$P/fern.py" "$D" "${1:-330}"
timeout 60 "$G" --headless --path "$P" -s res://fern.gd -- rein "$D" "$R/oathlight/figures/game" 2>&1 | grep -E "SCRIPT|ERROR:"
rm -r "$D"
