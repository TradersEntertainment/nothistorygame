#!/bin/bash
# kadro_cek.sh <0|1> [liste]: bütün kadronun duruş + iki adım karesi, 3 yön; 10'ar model
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; E=$1; [ $E = 0 ] && export GDERI_KUMAS0=1
export T=900 O=$S/kadro$E; mkdir -p $O
paste -sd,,,,,,,,,'\n' ${2:-son.txt} | while read L; do ./cek.sh _k$E "${L%%,}" dur:3,yuru:4,yuru:11 0,45,90 < /dev/null; done > $S/kadro$E.log
date > $S/BITTI_kadro$E
