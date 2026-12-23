#!/bin/bash
# paket.sh <çözüm>: 150 modelin verisi assets'e; eski deneme dosyaları silinir (yalnız benim ürettiklerim)
S=/tmp/claude-0/s/986356826775/scratchpad; cd /home/user/nothistorygame; D=assets/models/g/kadro/kumas
export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
rm -f $D/*.json
L=$(paste -sd, $S/son.txt)
for k in 0 1 2 3; do python3 tools/model/kumas43_paketle.py $S/poz2 $S/$1 --ad $L --parca $k/4 > $S/paket$k.log 2>&1 & done; wait
python3 -c "
import sys; sys.path.insert(0,'tools/model'); import kumas43_paketle as P; print('katalog',len(P.katalog('$D')))" > $S/paket.log 2>&1
date > $S/BITTI_paket
