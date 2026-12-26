#!/bin/bash
# Grosse Bilder fuer die Gespraeche neu rechnen: Figur aus dem Spiel, Landschaft dahinter, nach oathlight/faces.
# Nach jeder Aenderung an einer Figur, die spricht. gesichter.sh tarin,falk rechnet nur diese.
. "$(dirname "$0")/umgebung.sh"; export S NUR=$1; P=$R/werkzeug/figuren; mkdir -p "$S/bilder" "$R/oathlight/faces"
timeout 90 xvfb-run -a -s "-screen 0 1600x1100x24" "$G" --path "$P" --rendering-driver opengl3 --audio-driver Dummy res://style/gesichter.tscn 2>&1 | grep -E "rror"
python3 "$R/werkzeug/gesichter.py" "$S/bilder" "$R/oathlight/faces" $1
