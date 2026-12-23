#!/bin/bash
# grup.sh <bölen> : bütün lamba grupları ayrı ayrı (GRUPLU), 2 süreç
cd /root/is/blender; B=${1:-2}; S=oda,zemin,duvar,mob,esya,yer,cita,cekmece,damga,kol,saathalka,takvim,kurucu,kure; export S B
export GRUPLU=${GRUPLU:-hepsi}
is(){ g=$1; b=$(( $2 / B )); s=$S; case $g in dosya|kapsul) s=$S,$g;; esac; v/bin/python isikla.py buro $g $b $3 $s > buro/log/g_${g%%,*}.log 2>&1; grep -hE "ISIKLA_BITTI|Error" buro/log/g_${g%%,*}.log; }
export -f is
printf '%s\n' ${IS:-"oda:1536:10" "mob:1024:10" "esya:1024:10" "zemin:1024:10" "duvar:768:10" "yer:384:16" "kure,cekmece,kurucu,takvim:256:16" "cita,damga,kol,saathalka:128:16" "dosya:256:16" "kapsul:128:16"} | xargs -P ${P:-2} -I{} bash -c 'IFS=: read g b s <<< "{}"; is $g $b $s'
echo GRUP_BITTI
