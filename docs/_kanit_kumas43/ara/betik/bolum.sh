#!/bin/bash
# bölüm koşuları tek tek
S=/tmp/claude-0/s/986356826775/scratchpad; cd /home/user/nothistorygame; mkdir -p $S/bl; rm -f $S/BITTI_bolum
for b in ${@:-20o 28o 10a 13:city 26 17 3}; do n=${b%%:*}; a=--autotest; [ "$b" != "$n" ] && a=--autotest=${b##*:}
t=$(date +%s); timeout 2400 godot --headless --path . -- --chapter=$n $a > $S/bl/$n.log 2>&1; r=$?
echo "$b kod=$r süre=$(( $(date +%s)-t ))s PASS=$(grep -cE '\bPASS\b' $S/bl/$n.log) FAIL=$(grep -cE '\bFAIL\b' $S/bl/$n.log) SCRIPTERROR=$(grep -c 'SCRIPT ERROR' $S/bl/$n.log) | $(grep -E 'VISAUDIT |KAVRAMAAUDIT |AUTOTEST' $S/bl/$n.log | tail -4 | cut -c1-200 | tr '\n' ' ')" >> $S/bl/ozet.txt; done
date > $S/BITTI_bolum
