#!/bin/bash
# Schnellpruefung: Laesst sich alles uebersetzen? Erwartet "LADEN true"
. "$(dirname "$0")/umgebung.sh"
timeout 90 "$G" --headless --path oathlight --import 2>&1 | grep -E -A3 'SCRIPT|rror:' | head -20
timeout 60 "$G" --headless --path oathlight -s "$R/werkzeug/laden.gd" 2>&1 | grep -E -A3 "rror|LADEN" | head
