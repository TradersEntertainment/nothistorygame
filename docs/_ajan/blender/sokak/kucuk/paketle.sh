#!/bin/bash
# paketle.sh <hedefler> <çıkış> [ac_a,karsi,..] : paket + içe aktarma + tur_cek
cd /root/is/blender/sokak; exec > ara.log 2>&1; P=/root/is/pk; T=/root/is/kucuk_g/assets/models/g/mekan_b1/sokak
/root/is/v/bin/python paket2.py $P $1 > pk.log 2>&1; grep "PAKET_BITTI\|EKSIK\|ESKI ISIK\|rror" pk.log
for f in $P/*; do b=$(basename $f); case $b in *.import) continue;; esac; cmp -s $f $T/$b || { cp $f $T/$b; echo "yeni $b"; }; done; cp /home/user/nothistorygame/scripts/level/sokak_model.gd /root/is/kucuk_g/scripts/level/
(cd /root/is/kucuk_g; timeout 1500 /root/is/gd/godot --headless --import > /root/is/import_g.log 2>&1); echo "ICE $(date -u +%H:%M)"
bash /root/is/arac/tur_cek.sh $2 $3
