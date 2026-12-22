#!/bin/bash
# cok_paket.sh <hedef> : bütün modelleri (ışık haritaları hariç) tek iş parçacığıyla paketler
cd /root/is/blender/sokak; IPLIK=1 nice -n 10 /root/is/v/bin/python paket2.py $1 bina1,bina3,bina5,bina4,bina2,bina2b,bina1b,cephe,araba,araba2,araba3,araba4,rogar,cop,moped,kedi_a,kedi_b,kedi_c,tepe,agac,agac_b,lamba,izgara,esik,bisiklet,kablolar,kepenk 2>&1 | grep "SADE\|ORTA\|rror\|line\|BITTI"
/root/is/v/bin/python isiyan.py $1/bina*.glb $1/cephe.glb $1/tepe.glb
