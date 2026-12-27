#!/bin/bash
# s43.sh <proj> <etiket> args... : serit43 bassiz olcu
P=$1; E=$2; shift 2; cd $P
timeout 300 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- "$@" > /root/is/log/s43_$E.txt 2>&1
