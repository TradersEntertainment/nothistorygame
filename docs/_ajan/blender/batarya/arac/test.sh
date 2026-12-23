#!/bin/bash
# test.sh <bölüm> : başsız autotest, özet
cd /home/user/nothistorygame; c=$1; L=/root/is/test/$c.log; t0=$(date +%s)
timeout 1500 /root/araclar/Godot_v4.4.1-stable_linux.x86_64 --headless --max-fps 20 --path . -- --chapter="$c" --autotest > $L 2>&1
echo "$c cikis=$? sure=$(( $(date +%s)-t0 )) $(grep -aE 'AUTOTEST (PASS|FAIL)' $L | tail -1 | cut -c1-120) SCRIPT=$(grep -ac 'SCRIPT ERROR' $L) VIS=$(grep -a '^VISAUDIT' $L | grep -vc '^VISAUDIT_ADAY') ADAY=$(grep -ac '^VISAUDIT_ADAY' $L) KAV=$(grep -ac '^KAVRAMAAUDIT' $L) ESYA=$(grep -a '^ESYAAUDIT OZET' $L | grep -o 'sorun=[0-9]*') REMOVED=$(grep -ac 'was removed' $L)" >> /root/is/test/ozet.txt
