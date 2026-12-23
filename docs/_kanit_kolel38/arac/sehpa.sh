#!/bin/bash
S=/tmp/claude-0/s/752809200498/scratchpad; cd /root/is/p/serit; bash $S/arac/yer.sh 1500 && timeout 150 xvfb-run -a -s '-screen 0 800x800x24' /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 600x600 res://tests/_k38/sehpa.tscn -- $S/st/sehpa.jpg > $S/st/sehpa.log 2>&1
