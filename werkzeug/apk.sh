#!/bin/bash
# Baut APK und Windows-Fassung nach $S/out. Vorher: einrichten.sh apk
# Braucht oathlight/oathlight-test.keystore (nie ins Repository) und das Passwort in OATH_KEY_PASS
. "$(dirname "$0")/umgebung.sh"; K=$R/oathlight/oathlight-test.keystore; A=$S/out/oathlight.apk; BT=$S/android-sdk/build-tools/36.1.0
[ -f "$K" ] && [ -n "$OATH_KEY_PASS" ] || { echo "Schluessel oder OATH_KEY_PASS fehlt. Keinen neuen Schluessel anlegen, sonst laesst sich nichts ueber die alte Fassung installieren."; exit 1; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$K GODOT_ANDROID_KEYSTORE_RELEASE_USER=romulus3d GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$OATH_KEY_PASS
rm -f "$A" "$S/out/Oathlight.exe"
timeout 400 "$G" --headless --path oathlight --export-release Android "$A" 2>&1 | grep -Ei -A2 'error|unable' | tail
timeout 200 "$G" --headless --path oathlight --export-release Windows "$S/out/Oathlight.exe" >/dev/null 2>&1
"$BT/apksigner" verify -v --print-certs "$A" 2>&1 | grep -E 'Verifies|SHA-256' | head -2; "$BT/aapt2" dump badging "$A" | grep ^package | cut -c1-90
"$BT/zipalign" -c -P 16 4 "$A" && echo aligned; ls -la "$S/out"
