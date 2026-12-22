#!/bin/bash
# isik_takim2.sh <bölen> : büro ışığı (RNM). bölen=1 tam boy, 2 yarım... dosya ve kapsul oyunda başta gizli: yalnız kendi pişmelerinde sahneye girerler.
cd /root/is/blender; B=${1:-1}; S=oda,zemin,duvar,mob,esya,yer,cita,cekmece,damga,kol,saathalka,takvim,kurucu,kure; L=buro/log; mkdir -p $L
is(){ g=$1; b=$(( $2 / B )); shift 2; s=$S; case $g in dosya|kapsul) s=$S,$g;; esac; v/bin/python isikla.py buro $g $b $1 $s > $L/i_${g%%,*}$YON.log 2>&1; grep -hE "^ISIKLA|Error" $L/i_${g%%,*}$YON.log; }
export -f is; export S B L
printf '%s\n' ${IS:-"oda:1536:40" "mob:1024:48" "esya:1024:48" "zemin:1024:48" "duvar:512:64" "yer:384:64" "kure,cekmece,kurucu,takvim:256:64" "cita,damga,kol,saathalka:128:64" "dosya:256:64" "kapsul:128:64"} | xargs -P ${P:-2} -I{} bash -c 'IFS=: read g b s <<< "{}"; is $g $b $s'
echo ISIK_BITTI
