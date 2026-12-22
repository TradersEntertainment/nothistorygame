#!/bin/bash
# tamboy.sh : tam boy ışık (12 örnek + arındırma), zemin 48, yansıma 3072/16. tam.log
cd /root/is/blender/sokak; rm -f isik.log; echo "BASLA $(date -u +%H:%M)" > tam.log
./toplu_isik.sh 12 1 '^(?!zemin)'; echo "YERLER $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "TAMBOY BITTI $(date -u +%H:%M)" >> tam.log
grep "HATA\|rror" isik.log | head -5; tail -1 tam.log; grep -c "^ISIK " isik.log
