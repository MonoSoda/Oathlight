# Gemeinsame Pfade. Arbeitsordner aendern: OATH_TMP=/anderer/ordner
R=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd); S=${OATH_TMP:-/tmp/oathlight}; G=$S/godot/Godot_v4.8-stable_linux.x86_64
export R S G; mkdir -p "$S/alle" "$S/bilder" "$S/out"; cd "$R"
