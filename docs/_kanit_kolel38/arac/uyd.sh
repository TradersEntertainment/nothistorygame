#!/bin/bash
# uyd.sh <kol> <tutus> <z tarama>
S=/tmp/claude-0/s/752809200498/scratchpad; cp /home/user/nothistorygame/tests/_kol28b/el_galeri.gd /root/is/p/serit/tests/_kol28b/; bash $S/arac/yer.sh 90 || exit 1; cd /root/is/p/serit
timeout ${SURE:-110} xvfb-run -a -s "-screen 0 1280x720x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_kol28b/el_galeri.tscn -- --kol=$1 --only=$2 --uydur --z=$3 --out=$S/bas 2>&1 | grep -E "^KOL[UGZK]|SCRIPT" | cut -c1-260
