#!/bin/bash
# pis.sh <küme:boy:spp>... sırayla pişir, paketle
S=${S:-/tmp/f1}; cd /root/is/blender/toplar
for q in "$@"; do IFS=: read k b s <<< "$q"; t=$(date +%s); timeout 3400 python3 pisir.py $k $b $s > $S/pis_$k.log 2>&1; c=$?; python3 ord_paket.py $k >> $S/pis_$k.log 2>&1; echo "$k cikis=$c $(( $(date +%s)-t ))sn $(tail -1 $S/pis_$k.log | cut -c1-120)"; done
echo PIS_BITTI
