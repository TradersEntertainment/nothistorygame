#!/bin/bash
# tur5.sh : beşinci tur: bakkal ve eczane binası, ağaçlar, çöp, araba5, kedi, tepe (doku + ışık), taşınan moped ve sarı steyşın, zemin, yansıma
cd /root/is/blender/sokak; echo "T5 $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina1 tepe bina2b bina1b; IPLIK=2 bash toplu_doku.sh 1024 cop araba5; IPLIK=2 bash toplu_doku.sh 512 kedi_a) & (IPLIK=2 bash toplu_doku.sh 2048 bina3 bina5 bina4 bina2; true) & wait
echo "T5 DOKU $(date -u +%H:%M)" >> tam.log
(IPLIK=2 /root/is/v/bin/python pisir_isik.py $(cat t5_a) 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) &
(IPLIK=2 /root/is/v/bin/python pisir_isik.py $(cat t5_b),tepe_1,tepe_2,agac_1,agac_b_1,agac_2,agac_b_2,agac_3,agac_b_3,agac_4,araba5_1,araba3_3,cop_1,cop_2,kedi_a_1,moped_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T5 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T5 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T5 BITTI $(date -u +%H:%M)" >> tam.log
