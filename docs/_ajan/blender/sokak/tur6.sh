#!/bin/bash
# tur6.sh : altıncı tur: kıraathanede televizyon, rögar malzemesi, bakkal üstündeki oda, tabelayı kapatan ağaç, kedi; zemin; yansıma + dükkân kuşağı
cd /root/is/blender/sokak; while pgrep -f tur5c.sh > /dev/null; do sleep 2; done; echo "T6 $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina5; IPLIK=2 bash toplu_doku.sh 1024 rogar) & (IPLIK=2 bash toplu_doku.sh 2048 bina1; IPLIK=2 bash toplu_doku.sh 512 kedi_a) & wait
echo "T6 DOKU $(date -u +%H:%M)" >> tam.log
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina5_1,bina5_2,bina5_3 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1,bina4_2,agac_b_1,rogar_1,rogar_2,rogar_3,rogar_4,kedi_a_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T6 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T6 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 24 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T6 DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T6 BITTI $(date -u +%H:%M)" >> tam.log
