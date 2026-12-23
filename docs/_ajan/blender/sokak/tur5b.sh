#!/bin/bash
# tur5b.sh : tur 5 ikinci pişirme: sprey yazı, kubbe malzemesi, moped yeri
cd /root/is/blender/sokak; echo "T5B $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina1) & (IPLIK=2 bash toplu_doku.sh 2048 tepe) & wait
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py tepe_1,tepe_2,moped_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T5B YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T5B BITTI $(date -u +%H:%M)" >> tam.log
