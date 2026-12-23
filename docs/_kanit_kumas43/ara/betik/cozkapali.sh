#!/bin/bash
# cozhepsi.sh çıktı sıra parça
cd /tmp/claude-0/s/986356826775/scratchpad; mkdir -p $1
export NUMBA_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
cat $2 | xargs -P$3 -I{} sh -c "python3 /tmp/claude-0/s/986356826775/scratchpad/arac2/tools/model/kumas43.py /tmp/claude-0/s/986356826775/scratchpad/poz2 $1 --ad {} $4 > $1/{}.log 2>&1"
touch $1/BITTI_K
