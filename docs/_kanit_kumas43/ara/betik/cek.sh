#!/bin/bash
# cek.sh ek modeller kareler yonler  (GDERI_KUMAS0 dışarıdan)
cd /home/user/nothistorygame; S=/tmp/claude-0/s/986356826775/scratchpad; mkdir -p ${O:-$S/o}
ISIK_TEMAS0=1 timeout ${T:-115} xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 30 --path . --resolution 420x640 res://tests/_kumas43/cek.tscn -- cikti=${O:-$S/o} modeller=$2 kareler=$3 yonler=$4 ek=$1 > $S/cek$1.log 2>&1
grep -E "SCRIPT ERROR|SHADER ERROR|KUMAS43|add_child|CEK" $S/cek$1.log | head
