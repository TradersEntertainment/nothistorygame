#!/bin/bash
# zincir2.sh <kuyruk> <ışık süzgeci> <çıkış> : seçili yerlerin taslak ışığı + zemin + yansıma + paket + kareler
cd /root/is/blender/sokak; while ! grep -q "KUYRUK BITTI $1" doku.log; do sleep 2; done; rm -f isik.log; ./toplu_isik.sh 8 0.5 "$2"
(IPLIK=2 /root/is/v/bin/python pisir_isik.py zemin 16 0.5 2>&1 | grep "^ISIK\|rror" >> isik.log) & (IPLIK=2 /root/is/v/bin/python yansi2.py 1536 8 2>&1 | grep "^YANSI\|rror\|line" >> isik.log) & wait
rm -f /root/is/kucuk/assets/models/g/mekan_b1/sokak/*.glb /root/is/kucuk/assets/models/g/mekan_b1/sokak/*.glb.import; SURE=300 ./deney.sh $3 sokak,ac_a,cadde,karsi > deney.log 2>&1; cat deney.log; grep "HATA\|rror" isik.log | head -5
