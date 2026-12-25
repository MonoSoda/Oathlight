#!/bin/bash
# einrichten.sh      : Godot fuer Tests und Bilder
# einrichten.sh apk  : dazu Exportvorlagen und Android-SDK, etwa 2 GB. Nimmt die SDK-Lizenzen an
set -e; . "$(dirname "$0")/umgebung.sh"
U=https://github.com/godotengine/godot/releases/download/4.8-stable
if [ ! -x "$G" ]; then
	mkdir -p "$S/godot"; curl -fsSL -o "$S/godot/g.zip" $U/Godot_v4.8-stable_linux.x86_64.zip
	unzip -qo "$S/godot/g.zip" -d "$S/godot"; rm "$S/godot/g.zip"
fi
python3 -c "import PIL, numpy, scipy, shapely" 2>/dev/null || pip install -q pillow numpy scipy shapely
timeout 170 "$G" --headless --path oathlight --import >/dev/null 2>&1 || true
if [ "$1" = apk ]; then
	T=$HOME/.local/share/godot/export_templates/4.8.stable
	if [ ! -f "$T/android_release.apk" ]; then
		mkdir -p "$T"; curl -fsSL -o "$S/t.tpz" $U/Godot_v4.8-stable_export_templates.tpz
		unzip -qoj "$S/t.tpz" templates/android_debug.apk templates/android_release.apk templates/version.txt templates/windows_release_x86_64.exe -d "$T"; rm "$S/t.tpz"
	fi
	A=$S/android-sdk
	if [ ! -d "$A/build-tools/36.1.0" ]; then
		mkdir -p "$A/cmdline-tools"; curl -fsSL -o "$S/c.zip" https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip
		unzip -qo "$S/c.zip" -d "$A/cmdline-tools"; mv "$A/cmdline-tools/cmdline-tools" "$A/cmdline-tools/latest"; rm "$S/c.zip"
		M=$A/cmdline-tools/latest/bin/sdkmanager; (yes || true) | "$M" --sdk_root="$A" --licenses >/dev/null
		"$M" --sdk_root="$A" "platform-tools" "platforms;android-36" "build-tools;36.1.0" "build-tools;35.0.1" >/dev/null
	fi
	J=$(dirname "$(dirname "$(readlink -f "$(command -v javac || command -v java)")")"); C=$HOME/.config/godot/editor_settings-4.8.tres
	mkdir -p "$(dirname "$C")"
	[ -f "$C" ] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$J" "$A" > "$C"
	# Godot legt die Datei beim ersten Start selbst an, dann stehen dort falsche Pfade
	sed -i "s#^export/android/java_sdk_path = .*#export/android/java_sdk_path = \"$J\"#; s#^export/android/android_sdk_path = .*#export/android/android_sdk_path = \"$A\"#" "$C"
fi
echo "Bereit: $("$G" --version 2>/dev/null)"
