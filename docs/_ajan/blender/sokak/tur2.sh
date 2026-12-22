#!/bin/bash
# tur2.sh : ikinci tur ışığı: kuyruklar bitince tepe, sokak lambası ve kepenk dışındaki her yer + zemin + yansıma. tam.log
cd /root/is/blender/sokak; while [ $(grep -c "KUYRUK BITTI kuy4" doku.log) -lt 2 ] || ! tail -20 doku.log | grep -q "BITTI esik\|KUYRUK BITTI kuy3a"; do sleep 3; done
rm -f isik.log; echo "BASLA $(date -u +%H:%M)" > tam.log; ./toplu_isik.sh 12 1 '^(?!zemin|tepe|lamba|kepenk)'; echo "YERLER $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "TUR2 BITTI $(date -u +%H:%M)" >> tam.log; grep "HATA\|rror" isik.log | head -5; tail -1 tam.log; grep -c "^ISIK " isik.log
