#!/bin/bash
# doku2.sh bitince mob yeniden (pirinç)
cd /root/is/blender/yatak; rm -f /root/is/doku3.son; while [ ! -f /root/is/doku.son ]; do sleep 3; done
nice -n 5 ../v/bin/python bake.py mob 4096 2048 > pis_mob.log 2>&1; date -u +%T > /root/is/doku3.son
