#!/bin/bash
# zincir.sh <pid>: den.sh bitince bölümler
cd /root/is/w43
while kill -0 $1 2>/dev/null; do sleep 2; done
./ci43.sh d m3 0 3 10a 12:nihat 13:city 20 22 23 26 28o 31o 35o 43o > ci/m3.out 2>&1
