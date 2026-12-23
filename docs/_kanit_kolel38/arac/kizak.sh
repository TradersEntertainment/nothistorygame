#!/bin/bash
# kizak.sh <proj> <ad> [arg...]: kizak_is karesi (yer bekler)
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; ad=$2; shift 2; cd $P; bash $S/arac/yer.sh 1500 || exit 1
timeout 400 xvfb-run -a -s '-screen 0 800x800x24' /root/is/godot/godot --path . --rendering-driver opengl3 --resolution 480x480 res://tests/_k38/kizak_is.tscn -- cik=$S/st/$ad.jpg "$@" > $S/st/$ad.log 2>&1
