#!/bin/bash
# tur8b.sh : bakkalın yeri, rögarın yeri, zemin, dükkân yansıması
cd /root/is/blender/sokak; echo "T8B $(date -u +%H:%M)" >> tam.log
IPLIK=2 bash toplu_doku.sh 2048 bina1 & IPLIK=2 bash toplu_doku.sh 2048 bina5 & wait; echo "T8B DOKU $(date -u +%H:%M)" >> tam.log
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py rogar_2 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T8B ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T8B BITTI $(date -u +%H:%M)" >> tam.log
