#!/bin/bash
# tur9b.sh : yüzler, kapı basamağı, savrulmuş yapraklar, birikinti; zemin ışığı
cd /root/is/blender/sokak; echo "T9B $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina1 cephe) & (IPLIK=2 bash toplu_doku.sh 1024 yaprak2; IPLIK=2 bash toplu_doku.sh 2048 bina5) & wait; echo "T9B DOKU $(date -u +%H:%M)" >> tam.log
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1,cephe_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py yaprak2_1,yaprak2_2,yaprak2_3,bina5_1,bina5_2,bina5_3 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T9B YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T9B BITTI $(date -u +%H:%M)" >> tam.log
