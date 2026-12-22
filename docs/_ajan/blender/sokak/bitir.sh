#!/bin/bash
# bitir.sh <çıkış> : ışık bitince hepsini paketler, GARAJ2'li deneme projesine alır, içe aktarır, beş kareyi çeker
cd /root/is/blender/sokak; until grep -q "TUR2 BITTI" tam.log; do sleep 3; done
P=/root/is/pk; rm -rf $P; mkdir -p $P; [ -s /root/is/yn_garaj_yeni.png ] && cp /root/is/yn_garaj_yeni.png /root/is/yn_garaj.png
/root/is/v/bin/python paket2.py $P > pk.log 2>&1; grep "PAKET_BITTI\|EKSIK\|rror" pk.log
S=/root/is/kucuk_g/assets/models/g/mekan_b1/sokak; rm -rf $S; mkdir -p $S; cp $P/* $S/
cp /home/user/nothistorygame/docs/_ajan/blender/sokak/sokak_model_yeni.txt /root/is/kucuk_g/scripts/level/sokak_model.gd
(cd /root/is/kucuk_g; timeout 1800 /root/is/gd/godot --headless --import > /root/is/import_g.log 2>&1); echo "ICE $(date -u +%H:%M)"
mkdir -p $1; SAYIM=1 SURE=1500 bash /root/is/arac/kare_g.sh $1 sokak,ac_a,ac_b,cadde,karsi 2>&1 | grep -v "at: \|vsync"; echo "BITIR BITTI $(date -u +%H:%M)"
