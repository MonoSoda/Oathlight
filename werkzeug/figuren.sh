#!/bin/bash
# figuren.sh orc,hunter : Figuren aus figuren/style/k_troops.gd neu backen und ins Spiel legen (oathlight/figures/game)
# figuren.sh foto       : Bilder der Truppen nach $S/bilder/px_*.png
. "$(dirname "$0")/umgebung.sh"; P=$R/werkzeug/figuren
[ -d "$P/.godot" ] || timeout 120 "$G" --headless --path "$P" --import >/dev/null 2>&1
if [ "$1" = foto ]; then
	timeout 60 xvfb-run -a -s "-screen 0 1600x960x24" "$G" --path "$P" --rendering-driver opengl3 --audio-driver Dummy res://style/neu_foto.tscn 2>&1 | grep -E "rror"; ls "$S"/bilder/px_*.png | wc -l; exit
fi
timeout 90 "$G" --headless --path "$P" -s res://style/k_bake.gd -- "$1" 2>&1 | grep -E "STAT|rror|at:"
for f in ${1//,/ }; do cp "$P/style/game/$f.res" "$R/oathlight/figures/game/"; [ -f "$P/style/game/${f}_fein.res" ] && cp "$P/style/game/${f}_fein.res" "$R/oathlight/figures/game/"; done; true
