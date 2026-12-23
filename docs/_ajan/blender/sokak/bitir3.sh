#!/bin/bash
# bitir3.sh <çıkış> : ışık bitince değişenleri depodaki paketin kopyası üstüne paketler, deneme projesine alır, içe aktarır, beş kareyi çeker. günlük: bitir.log
cd /root/is/blender/sokak; exec > bitir.log 2>&1; until grep -q "TUR3 BITTI" tam.log; do sleep 3; done
P=/root/is/pk; S=/home/user/nothistorygame/assets/models/g/mekan_b1/sokak; rm -rf $P; mkdir -p $P; cp $S/* $P/
/root/is/v/bin/python paket2.py $P agac,agac_b,kedi_b,bina1,bina1b,bina2,bina2b,bina3,bina4,bina5,cephe,rogar,izgara,kablolar,isik,zemin_isik,yansi > pk.log 2>&1; grep "PAKET_BITTI\|EKSIK\|ESKI ISIK\|rror" pk.log
T=/root/is/kucuk_g/assets/models/g/mekan_b1/sokak; for f in $P/*; do b=$(basename $f); cmp -s $f $T/$b || cp $f $T/$b; done; cp /home/user/nothistorygame/scripts/level/sokak_model.gd /root/is/kucuk_g/scripts/level/
(cd /root/is/kucuk_g; timeout 1500 /root/is/gd/godot --headless --import > /root/is/import_g.log 2>&1); echo "ICE $(date -u +%H:%M)"
mkdir -p $1; SURE=900 bash /root/is/arac/kare_g.sh $1 sokak,ac_a,ac_b,cadde,karsi; echo "BITIR BITTI $(date -u +%H:%M)"
