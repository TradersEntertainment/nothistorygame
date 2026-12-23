#!/bin/bash
# kos4.sh <çıktı> <ad...>: en çok 4 paralel çözüm
c=$1; shift; mkdir -p $c
printf "%s\n" "$@" | NUMBA_NUM_THREADS=1 OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 xargs -P${P:-4} -I{} sh -c "python3 /home/user/nothistorygame/tools/model/kumas43.py /tmp/claude-0/s/986356826775/scratchpad/poz0 $c --ad {} > $c/{}.log 2>&1"
cat $c/*.log
