#!/bin/bash
# zincir4.sh <pid1> <pid2>: çekim kuyrukları bitince taban denetimleri, sonra 13 bölüm (kopya d, etiket m4)
cd /root/is/w43
while kill -0 $1 2>/dev/null || kill -0 $2 2>/dev/null; do sleep 3; done
date -u +%H:%M > ci/m4.out
./den.sh d m4 >> ci/m4.out 2>&1
./ci43.sh d m4 0 3 10a 12:nihat 13:city 20 22 23 26 28o 31o 35o 43o >> ci/m4.out 2>&1
echo BITTI >> ci/m4.out
