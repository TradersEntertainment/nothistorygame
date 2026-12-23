#!/bin/bash
# tur8c.sh : bakkalın kazağı, zemin ışığı (rögar taşındı), dükkân yansıması
cd /root/is/blender/sokak; echo "T8C $(date -u +%H:%M)" >> tam.log
IPLIK=3 bash toplu_doku.sh 2048 bina1; echo "T8C DOKU $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T8C ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T8C BITTI $(date -u +%H:%M)" >> tam.log
