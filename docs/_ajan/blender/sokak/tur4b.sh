#!/bin/bash
# tur4b.sh : tur 4 ikinci pişirme: eşik yaprakları, tepe ışığı, taşınan moped ve skuter, zemin, yansıma
cd /root/is/blender/sokak; echo "T4B $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 esik; IPLIK=2 bash toplu_doku.sh 512 izgara birikinti; IPLIK=2 /root/is/v/bin/python pisir_isik.py esik_1,izgara_1,izgara_2,izgara_3,birikinti_1,birikinti_2,birikinti_3,birikinti_4,birikinti_5,birikinti_6,birikinti_7,birikinti_8 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) &
(IPLIK=2 /root/is/v/bin/python pisir_isik.py tepe_1,tepe_2,moped_1,skuter_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T4B YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T4B ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T4B BITTI $(date -u +%H:%M)" >> tam.log
