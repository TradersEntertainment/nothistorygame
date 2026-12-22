#!/bin/bash
# zincir.sh <kuyruk> <çıkış> : doku kuyruğu bitince taslak ışık + paket + kareler
cd /root/is/blender/sokak; while ! grep -q "KUYRUK BITTI $1" doku.log; do sleep 3; done; rm -f isik.log; ./hepsi2.sh 8 0.5 1536 8; rm -f /root/is/kucuk/assets/models/g/mekan_b1/sokak/*; SURE=300 ./deney.sh $2 sokak,ac_a,cadde,karsi > deney.log 2>&1; cat deney.log; grep -c "^ISIK " isik.log; grep "HATA\|rror" isik.log | head -5
