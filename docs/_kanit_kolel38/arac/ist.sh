#!/bin/bash
# ist.sh <proj> <ad> "<is>" [arg...] -> $S/st/<ad>.jpg
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; ad=$2; is=$3; shift 3; cp /home/user/nothistorygame/tests/_k38/istasyon.* $P/tests/_k38/; bash $S/arac/yer.sh 100 || exit 1; cd $P
timeout ${SURE:-112} xvfb-run -a -s "-screen 0 900x900x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 640x640 --fixed-fps 60 res://tests/_k38/istasyon.tscn -- cik=$S/st/$ad.jpg is="$is" "$@" > $S/st/$ad.log 2>&1; echo "IST $ad kod=$?"
grep -h "SCRIPT ERROR\|Parse Error\|KAVRAMAAUDIT" $S/st/$ad.log | sort | uniq -c
