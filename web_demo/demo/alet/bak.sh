#!/usr/bin/env bash
# bak.sh <onad> [seçenek=değer...]: demoyu tarayıcısız, ekran dışında açar; kareleri <onad>_<ad>.jpg yazar (yapım gerekmez, ~15 sn).
#   bash alet/bak.sh C:/oyun/kare/web/deneme "gor=arka:0,2,9,0,1,0" say=1     · bot=1 adim=atis2
# SURE: en çok saniye (60) · BOY: pencere (1280x720)
export APPDATA='C:\oyun\web\appdata_ordu' LOCALAPPDATA='C:\oyun\web\appdata_ordu' MSYS_NO_PATHCONV=1
P=$(cd "$(dirname "$0")/.." && pwd -W); k=$1; shift
# Yeni class_name ya da ses/doku geldiyse önce içe aktar (tür listesi yenilenir)
sn=$(find "$P/kod" "$P/pismis" -name '*.gd' -newer "$P/.godot/global_script_class_cache.cfg" -print -quit 2>/dev/null)
if [ -n "$sn" ] && [ "$(grep -rh "^class_name" "$P/kod" | wc -l)" != "$(grep -o "\"class\"" "$P/.godot/global_script_class_cache.cfg" | wc -l)" ]; then
	C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --headless --path "$P" --import >/dev/null 2>&1
fi
timeout ${SURE:-60} C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --path "$P" --rendering-driver opengl3 --audio-driver Dummy \
	--resolution ${BOY:-1280x720} --position -6000,-1430 -- kare_yaz=$k "$@" 2>&1 | grep -vE "^$|SSAO|SSIL|environment_set|Godot Engine|OpenGL API|WARNING: Screen"
