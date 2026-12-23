#!/bin/bash
# tir.sh <proj> "<is>" [ENV=..]: başsız tırmanma ölçümü ; CIZ=<ad> verilirse çizimli (st/<ad>_*)
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; is=$2; shift 2; bash $S/arac/yer.sh 300 || exit 1; cd $P
if [ -n "$CIZ" ]; then
env "$@" timeout ${SURE:-110} xvfb-run -a -s "-screen 0 800x800x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 560x560 --fixed-fps 60 res://tests/_k38/tirman.tscn -- cik=$S/st ad=$CIZ is="$is" sn=${SN:-1.6} 2>&1 | grep "^TIRMAN\|SCRIPT\|rse Error\|CLIMBAUDIT"
else
env "$@" timeout ${SURE:-110} /root/is/godot/godot --headless --fixed-fps 60 --path . res://tests/_k38/tirman.tscn -- is="$is" sn=${SN:-4} 2>&1 | grep "^TIRMAN\|SCRIPT\|rse Error\|CLIMBAUDIT" | sort | uniq -c | sort -rn | head -40
fi
