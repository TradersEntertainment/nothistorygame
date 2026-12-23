#!/bin/bash
# k.sh etiket ORTAM...  kalkan sahnesi (temiz+iz surumu agacta)
S=/tmp/claude-0/s/759067349743/scratchpad; cd /home/user/hiz_a; e=$1; shift
env ELIZ=1 "$@" timeout 170 $S/godot/godot --headless --fixed-fps 60 --path . $S/uzak/${SAHNE:-kalkan}.tscn > $S/uzak/$e.txt 2>&1
echo "$e SE=$(grep -c 'SCRIPT ERROR' $S/uzak/$e.txt) ayr=$(grep -c 'bas=ayr' $S/uzak/$e.txt) $(grep ELIZSAY $S/uzak/$e.txt | tail -1)"
