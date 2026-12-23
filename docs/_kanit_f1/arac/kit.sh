#!/bin/bash
# kit.sh <çıktı> <sahne> "<kameralar>" ["parça listesi"]  (tek ekranlı Godot)
cd /home/user/nothistorygame; mkdir -p "$1"
[ -n "$4" ] && export PARCA="$4"
SAHNE=$2 KAM="$3" timeout 110 xvfb-run -a godot --path . res://tests/_cevre/ordugah_kit.tscn --resolution ${COZ:-1600x900} -- out="$1" > "$1/_$2.log" 2>&1
grep -a "^KARE\|SCRIPT ERROR\|SHADER ERROR\|Parse Error\|WARNING: ordu" "$1/_$2.log"; grep -a -A3 "SCRIPT ERROR" "$1/_$2.log" | head -12
