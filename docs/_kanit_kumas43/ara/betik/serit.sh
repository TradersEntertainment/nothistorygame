#!/bin/bash
# serit.sh ek modeller kip hiz n [ek argümanlar]
cd /home/user/nothistorygame; S=/tmp/claude-0/s/986356826775/scratchpad; mkdir -p $S/s$1
timeout ${T:-115} xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- kare=$S/s$1 modeller=$2 kip=$3 hiz=$4 n=$5 ${@:6} > $S/serit$1$3.log 2>&1
grep -E "SCRIPT ERROR|SHADER ERROR" $S/serit$1$3.log | head -3; ls $S/s$1
