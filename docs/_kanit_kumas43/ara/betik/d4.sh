#!/bin/bash
# d.sh <çıktı> <liste> <iş>
S=/tmp/claude-0/s/986356826775/scratchpad; cd $S
export OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
xargs -P$3 -I{} sh -c "[ -s $1/{}.json ] || python3 arac4/tools/model/kumas43.py poz2 $1 --ad {} > $1/{}.log 2>&1" < $2
date > $1/BITTI_$2
