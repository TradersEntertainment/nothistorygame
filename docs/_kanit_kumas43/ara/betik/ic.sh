#!/bin/bash
# ic.sh <klasör> <liste> <iş>: iç kat içeri (isaret'ten sonra) -> <klasör>/iceri.txt
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S; export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
xargs -P$3 -I{} sh -c "grep -q '^{} ' $1/iceri.txt 2>/dev/null || python3 /home/user/nothistorygame/tools/model/kumas43.py poz2 $1 iceri --ad {} >> $1/iceri.txt 2>> $1/iceri_hata.txt" < $2
date > $1/BITTI_iceri
