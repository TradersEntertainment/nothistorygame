#!/bin/bash
# govde.sh <proj> "<is>" [n] [ENV=..]: ön kolun gövde içindeki payı
S=/tmp/claude-0/s/752809200498/scratchpad; P=/root/is/p/$1; is=$2; n=${3:-3}; shift 3; bash $S/arac/yer.sh 300 || exit 1; cd $P
env "$@" timeout ${SURE:-110} /root/is/godot/godot --headless --fixed-fps 60 --path . res://tests/_k38/gomme.tscn -- yalniz=govde "is=$is" n=$n 2>&1 | grep "GOVDE\|SCRIPT\|rse Error"
