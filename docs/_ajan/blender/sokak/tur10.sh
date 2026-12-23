#!/bin/bash
# tur10.sh : bakkal ve kahveci yüzleri, HIRDAVAT kepengine ışık, cumba ve zemin penceresi, kapı lambası, korkuluk; zemin; bütün yansımalar
cd /root/is/blender/sokak; echo "T10 $(date -u +%H:%M)" >> tam.log
isl() { grep "^ISIK\|rror\|HATA" >> isik.log; }
(IPLIK=2 bash toplu_doku.sh 2048 bina1 cephe) & (IPLIK=2 bash toplu_doku.sh 2048 bina2b bina5) & wait; echo "T10 DOKU $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yerlesim2.py > /dev/null
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina1_1,cephe_1,moped_2,bisiklet_1,skuter_1,cop_1 12 1 2>&1 | isl) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py bina2b_3,bina2b_1,bina2b_2,bina5_1,bina5_2,bina5_3,agac_1 12 1 2>&1 | isl) & wait
echo "T10 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | isl; echo "T10 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T10 DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T10 BITTI $(date -u +%H:%M)" >> tam.log
