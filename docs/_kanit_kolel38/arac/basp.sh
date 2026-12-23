#!/bin/bash
# basp.sh <ad> arg...
S=/tmp/claude-0/s/752809200498/scratchpad; ad=$1; shift; cp /home/user/nothistorygame/tests/_k38/bas_parmak.* /root/is/p/serit/tests/_k38/; bash $S/arac/yer.sh 90 || exit 1; cd /root/is/p/serit
timeout 90 xvfb-run -a -s "-screen 0 1280x720x24" /root/is/godot/godot --path . --rendering-driver opengl3 res://tests/_k38/bas_parmak.tscn -- cik=$S/bas/$ad.jpg "$@" 2>&1 | grep -E "SCRIPT|Parse|rror:" 
