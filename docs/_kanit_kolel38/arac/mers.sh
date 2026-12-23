#!/bin/bash
# mer.sh <ad> [ENV=..]: oyuncunun merdiven tutuşu (jest)
S=/tmp/claude-0/s/752809200498/scratchpad; ad=$1; shift; cd /root/is/p/serit; bash $S/arac/yer.sh 600 || exit 1
env "$@" timeout 100 xvfb-run -a -s "-screen 0 1280x720x24" /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_k38/oyuncu.tscn -- kol=$KOL tur=${TUR:-mer1.4,mer1.52,mer1.62,mer1.76} bak=${BAK:--0.3} cik=$S/st/$ad.jpg sut=2 gen=1280 2>&1 | grep -E "SCRIPT|Error"
