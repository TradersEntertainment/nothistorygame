#!/bin/bash
# ara_paket.sh <hedefler> <çıkış> <kameralar> : /root/is/pk üstüne paketler, deneme projesine alır, içe aktarır, kare çeker. günlük: ara.log
cd /root/is/blender/sokak; exec > ara.log 2>&1; P=/root/is/pk; T=/root/is/kucuk_g/assets/models/g/mekan_b1/sokak
/root/is/v/bin/python paket2.py $P $1 > pk.log 2>&1; grep "PAKET_BITTI\|EKSIK\|ESKI ISIK\|rror" pk.log
for f in $P/*; do b=$(basename $f); cmp -s $f $T/$b || { cp $f $T/$b; echo "yeni $b"; }; done; cp /home/user/nothistorygame/scripts/level/sokak_model.gd /root/is/kucuk_g/scripts/level/
(cd /root/is/kucuk_g; timeout 1500 /root/is/gd/godot --headless --import > /root/is/import_g.log 2>&1); echo "ICE $(date -u +%H:%M)"
mkdir -p $2; SURE=900 bash /root/is/arac/kare_g.sh $2 $3; echo "ARA BITTI $(date -u +%H:%M)"
