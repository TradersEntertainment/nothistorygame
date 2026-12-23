#!/bin/bash
# st.sh <proj> <ad> <is> [diğer arg...]  → scratchpad/st/<ad>_*.jpg
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; ad=$2; is=$3; shift 3; mkdir -p $S/st; cd $P
bash $S/arac/yer.sh 600 || exit 1
timeout ${SURE:-110} xvfb-run -a -s "-screen 0 800x800x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 560x560 --fixed-fps 60 res://tests/_k38/studyo43.tscn -- cik=$S/st ad=$ad is="$is" "$@" > $S/st/$ad.log 2>&1
grep -h "^STUDYO\|SCRIPT ERROR\|Parse Error\|^STOLC\|^STDON\|^STBIL\|KAVRAMAAUDIT" $S/st/$ad.log
