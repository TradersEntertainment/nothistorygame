#!/bin/bash
# b26.sh etiket [ORTAM=..]...   bolum: BOL (varsayilan 26)
S=/tmp/claude-0/s/759067349743/scratchpad; cd /home/user/hiz_a
e=$1; shift
t0=$(date +%s)
env "$@" timeout ${SURE:-900} $S/godot/godot --headless --fixed-fps 60 --path . -- --chapter=${BOL:-26} --autotest > $S/uzak/$e.txt 2>&1
echo "$e cikis $? sure $(( $(date +%s)-t0 )) yuk $(cut -d' ' -f1-3 /proc/loadavg) SE=$(grep -c 'SCRIPT ERROR' $S/uzak/$e.txt) el=$(grep -c 'tur=el ' $S/uzak/$e.txt) $(grep -m1 AUTOTEST $S/uzak/$e.txt)"
