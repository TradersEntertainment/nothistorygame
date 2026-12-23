#!/bin/bash
# olc.sh <proj> <kip> <modeller> [ek...] : çizimsiz ölçüm
P=/root/is/w43/$1; K=$2; M=$3; shift 3; cd $P
timeout 110 /root/is/godot/godot --headless --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- kip=$K modeller=$M "$@" 2>&1 | awk "/SCRIPT ERROR/{n++; if(n<4)print; next} /KAY43|IZ43|AG43|CAL43|DON43/"
