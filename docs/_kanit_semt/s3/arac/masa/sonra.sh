#!/bin/bash
# birleşmiş kodda ölçüler, iki kol; her biri kendi veri klasöründe
S=/tmp/claude-0/s/883452612122/scratchpad; cd /home/user/nothistorygame
kos() { local ad=$1 sn=$2; shift 2; local t=$(date +%s); XDG_DATA_HOME=$S/veri_$ad timeout $sn $S/godot/godot --headless --path . "$@" > $S/sonra/$ad.txt 2>&1; echo "== $ad rc=$? sn=$(( $(date +%s)-t )) script_error=$(grep -c 'SCRIPT ERROR' $S/sonra/$ad.txt)" >> $S/sonra/ozet.txt; }
: > $S/sonra/ozet.txt
( kos cati_sehir 900 res://tests/_ist/cati_sehir.tscn -- --is=bot; kos semtcarp_kapali 900 res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst ) &
( kos tur15_2 600 res://tests/_ist/tur15_karma.tscn -- bolum=2; kos tur15_17o 600 res://tests/_ist/tur15_karma.tscn -- bolum=17o; kos semtcarp_acik 900 res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi --semt-arsa=1 ) &
wait
cat $S/sonra/ozet.txt; grep -hE "SEMTCARP OZET|T15KARMA|SEMT EKSIK|SEMTKUR|SEMT OZEL|SEMT ADSIZ" $S/sonra/*.txt | sort | uniq -c | cut -c1-240
