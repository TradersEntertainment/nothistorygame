#!/bin/bash
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; R=/home/user/nothistorygame
until [ -e son/BITTI_isaret ] && [ -e h3/BITTI ]; do sleep 5; done
for a in imparator giustiniani2 biz_erkek2 biz_erkek3 macar_elci latin_kaptan_v kolomb yakovos novo_madenci; do [ -e h3/$a.npz ] && cp h3/$a.npz h3/$a.json son/; grep "^$a " h3/iceri.txt >> son/iceri.txt; done
./ic.sh son son.txt 4
export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
rm -f son/diken.txt; ls son/*.npz | xargs -n1 basename | sed 's/.npz//' | xargs -P4 -I{} sh -c "python3 $R/tests/_kumas43/diken.py poz2 son {} >> son/diken.txt 2>> son/diken_hata.txt"
date > son/BITTI_diken
./paket.sh son
