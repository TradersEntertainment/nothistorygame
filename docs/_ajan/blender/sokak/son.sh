#!/bin/bash
# son.sh <çıkış> <kameralar> : ağları iki süreçte yeniden paketler, içe aktarır, kareleri çeker
S=/root/is/kucuk/assets/models/g/mekan_b1/sokak; cd /root/is/blender/sokak
(IPLIK=2 /root/is/v/bin/python paket2.py $S ${A1:-bina1,bina3,cephe} 2>&1 | grep "BITTI\|rror\|line\|ORTA\|PAY") & (IPLIK=2 /root/is/v/bin/python paket2.py $S ${A2:-bina5,bina4,bina2,bina2b} 2>&1 | grep "BITTI\|rror\|line\|ORTA\|PAY") & wait
SURE=900 ./deney.sh $1 $2 zemin_doku
