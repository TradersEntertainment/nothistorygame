#!/bin/bash
# icice.sh <proj> <etiket> <bolum[:cesit]> [sn]: iç içe geçen gövdeler (ICICE)
c=${3%%:*}; v=""; [ "$3" != "$c" ] && v="=${3#*:}"; mkdir -p /root/is/w43/ic/$2; L=/root/is/w43/ic/$2/$(echo $3|tr ':' '_').txt; cd /root/is/w43/$1
ICICE=1 PACE=1 timeout ${4:-500} /root/is/godot/godot --headless --path . --fixed-fps 60 -- --chapter=$c --autotest$v > $L 2>&1
echo "$3 kod=$? olay=$(grep -c '^ICICE t=' $L) pass=$(grep -c 'AUTOTEST PASS' $L) son=$(tail -1 $L | cut -c1-80)"
