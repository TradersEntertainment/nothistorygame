#!/bin/bash
# tur9.sh : kahveci ve bakkal, zemin (yamalar, birikintiler), arabasız eşya yansıması, dükkân yansıması
cd /root/is/blender/sokak; echo "T9 $(date -u +%H:%M)" >> tam.log
IPLIK=2 bash toplu_doku.sh 2048 bina1 & IPLIK=2 bash toplu_doku.sh 2048 bina5 & wait; echo "T9 DOKU $(date -u +%H:%M)" >> tam.log
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py bina5_1,bina5_2,bina5_3 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T9 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T9 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T9 DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 karsi_esya,yakin_esya 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T9 BITTI $(date -u +%H:%M)" >> tam.log
