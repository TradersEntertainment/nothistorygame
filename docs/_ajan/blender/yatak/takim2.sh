#!/bin/bash
# yatak takımı ayrı grup + RNM ışık
cd /root/is/blender/yatak; K="^(UV|PIS|ISIK|BITTI|YAYIN|ISIKLA)|Error|error|line"
rm -f out/ortu.glb
nice -n 2 ../v/bin/python bake.py ortu 4096 0 4 2>&1 | grep -E "$K" --line-buffered >> takim2.log
nice -n 2 ../v/bin/python bake.py mob 2048 0 4 2>&1 | grep -E "$K" --line-buffered >> takim2.log
MOD=yayin nice -n 2 ../v/bin/python bake.py esya 2048 1024 4 2>&1 | grep -E "$K" --line-buffered >> takim2.log
nice -n 2 ../v/bin/python ../isikla.py yatak ortu,mob,esya,oda 1024 48 oda,mob,ortu,esya 2>&1 | grep -E "$K" --line-buffered >> takim2.log
echo TAKIM2_BITTI >> takim2.log
