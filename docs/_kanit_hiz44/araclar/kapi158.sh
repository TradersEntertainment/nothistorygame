#!/bin/bash
# kapi158.sh kit etiket [P] : 158 model, eski/yerel; karma 16 dilim (1100 kare), tirman 8 dilim (170 kare)
export S=/tmp/claude-0/s/759067349743/scratchpad KIT=$1 ET=$2 SN=900; mkdir -p $S/k158_$2; : > $S/k158_$2/sonuc.txt
( for k in $(seq 0 15); do echo "karma $k/16 1100 0"; done; for k in $(seq 0 7); do echo "tirman $k/8 170 5"; done ) | xargs -P ${3:-2} -L1 bash -c '
ad=${ET}_$0_${1%/*}; r=$($S/cift.sh $ad sen=$0 modeller=hepsi parca=$1 kare=$2 isin=$3 2>&1 | tr "\n" " "); echo "$0 $1 | $r" >> $S/k158_$ET/sonuc.txt; case "$r" in *"KIYAS PASS"*) rm -f $S/e_$ad.bin $S/y_$ad.bin;; esac'
echo BITTI >> $S/k158_$2/sonuc.txt
