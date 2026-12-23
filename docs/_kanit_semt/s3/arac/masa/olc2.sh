#!/bin/bash
# olc.sh : anlık kopyada (yalnız kayıtlı kod) bayraklar AÇIK çarpışma ölçüsü + ayrıştırma
S=/tmp/claude-0/s/883452612122/scratchpad; cd $S/anlik2 || exit 1
mkdir -p $S/olc2
kos() { local ad=$1 sn=$2; shift 2; local t=$(date +%s); XDG_DATA_HOME=$S/veri_o2_$ad timeout $sn $S/godot/godot --headless --path . "$@" > $S/olc2/$ad.txt 2>&1; echo "== $ad rc=$? sn=$(( $(date +%s)-t )) script_error=$(grep -c 'SCRIPT ERROR' $S/olc2/$ad.txt)"; }
P=$(ls tests/*.tscn | grep -i parse | head -1)
kos parse 300 res://$P &
kos semtcarp_acik 900 res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi --semt-arsa=1 &
kos semt_arsa 600 res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1 &
wait
grep -h "PARSECHECK" $S/olc2/parse.txt | tail -1
grep -hE "SEMTCARP OZET|SEMTKUR|SEMTESKI|SEMT EKSIK|SEMT OZEL|SEMT GIZLE" $S/olc2/semtcarp_acik.txt | sort | uniq -c
grep -h "SEMTARSA" $S/olc2/semt_arsa.txt | tail -25 | cut -c1-220
grep -h -A2 "SCRIPT ERROR" $S/olc2/*.txt | sort | uniq -c | sort -rn | head -8 | cut -c1-200
