#!/bin/bash
# yeni.sh k n: k/yen.txt modellerine üç aday (α,diz) + pay kuralı
S=/tmp/claude-0/s/986356826775/scratchpad; cd /home/user/nothistorygame; export NUMBA_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
awk "NR%$2==$1" $S/k/yen.txt | while read ad; do for q in 1.0,1.0:y11 1.0,0.0:y10 0.0,1.0:y01; do D=$S/${q##*:}; mkdir -p $D; rm -f $D/$ad.npz
python3 tools/model/kumas43.py $S/poz2 $D --ad $ad --aday "${q%%:*}" < /dev/null >> $D/coz_$1.txt 2>> $D/hata_$1.txt
[ -e $D/$ad.npz ] && cp $D/$ad.npz $D/$ad.ham.npz_ && python3 tools/model/kumas43.py $S/poz2 $D isaret --ad $ad < /dev/null >> $D/isaret_$1.txt 2>> $D/hata_$1.txt; done; echo "$ad $(date +%H:%M:%S)" >> $S/yeni_$1.log; done
date > $S/BITTI_yeni_$1
