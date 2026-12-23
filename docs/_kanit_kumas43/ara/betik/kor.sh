#!/bin/bash
# kor.sh <liste> <klasör> <ek>: eleştirmen kareleri, oyundan; yürüme, hızlı yürüme, koşma
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; export T=900 O=$S/$2; mkdir -p $O; rm -f BITTI_$2
paste -sd,,,,,,,'\n' $1 | while read L; do L=$(echo $L | sed 's/,*$//'); ./cek.sh $3 "$L" yuru:4,yuru:11,yuru_hizli:4,kos:4,kos:10 45,90,225 < /dev/null; done > $S/$2.log
date > BITTI_$2
