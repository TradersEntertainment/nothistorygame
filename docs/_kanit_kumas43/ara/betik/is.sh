#!/bin/bash
# is.sh <klasör> <liste> <iş>: derinlik payı kuralı seçimi; satırlar <klasör>/isaret.txt
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S
export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
xargs -P$3 -I{} sh -c "grep -q '^{} ' $1/isaret.txt 2>/dev/null || python3 /home/user/nothistorygame/tools/model/kumas43.py poz2 $1 isaret --ad {} >> $1/isaret.txt 2>> $1/isaret_hata.txt" < $2
date > $1/BITTI_isaret
