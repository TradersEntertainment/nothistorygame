#!/bin/bash
# halat.sh <ad> [arg...]
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/${PR:-jest}; R=/home/user/nothistorygame; ad=$1; shift
cp $R/scripts/npc/g_deri.gd $P/scripts/npc/; cp $R/scripts/level/stage.gd $P/scripts/level/; cp $R/tests/_k38/halat.* $P/tests/_k38/; cp $R/scripts/npc/soldier.gd $P/scripts/npc/; cd $P
bash $S/arac/yer.sh 1500 || exit 1
timeout 90 xvfb-run -a -s '-screen 0 800x800x24' /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 480x480 res://tests/_k38/halat.tscn -- cik=$S/st/$ad.jpg "$@" > $S/st/$ad.log 2>&1
grep "HALATYAKIN\|HALATEL\|SCRIPT ERR\|Parse\|KAVRAMAAUDIT" $S/st/$ad.log | cut -c1-200
