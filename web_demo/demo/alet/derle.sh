#!/usr/bin/env bash
# Bütün betikleri derleyip hataları bir kez yazar (dışa aktarmadan, birkaç saniye): bash alet/derle.sh
export APPDATA='C:\oyun\web\appdata' LOCALAPPDATA='C:\oyun\web\appdata' MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/.."
/c/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --headless --path C:/oyun/web/demo -s alet/derle.gd 2>&1 | grep -E "Parse Error|Compile Error|at: GDScript::reload|DERLE" | grep -v "depended scripts" | paste - - 2>/dev/null | sed 's/SCRIPT ERROR: //; s/at: GDScript::reload//' | sort -u
