#!/usr/bin/env bash
# Bütün betikleri derleyip hataları bir kez yazar (dışa aktarmadan, birkaç saniye): bash alet/derle.sh
P=$(cd "$(dirname "$0")/.." && pwd -W); K=${P##*/}; case "$K" in is_*) K='C:\oyun\web\appdata_'${K#is_};; *) K='C:\oyun\web\appdata';; esac      # yap.sh ile aynı kural
export APPDATA="$K" LOCALAPPDATA="$K" MSYS_NO_PATHCONV=1; G=/c/oyun/godot/Godot_v4.4.1-stable_win64_console.exe
[ "$1" = tara ] && $G --headless --path "$P" --import > /dev/null 2>&1      # yeni class_name eklendiyse: bash alet/derle.sh tara
$G --headless --path "$P" -s alet/derle.gd 2>&1 | grep -E "Parse Error|Compile Error|at: GDScript::reload|DERLE" | grep -v "depended scripts" | paste - - 2>/dev/null | sed 's/SCRIPT ERROR: //; s/at: GDScript::reload//' | sort -u
