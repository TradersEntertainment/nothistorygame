#!/bin/bash
# kare2.sh <çıkış> <kameralar> : /root/is/pk → GARAJ2'li deneme projesi, içe aktar, kare çek
S=/root/is/kucuk_g/assets/models/g/mekan_b1/sokak; for f in /root/is/pk/*; do b=$(basename $f); cmp -s $f $S/$b || { case $b in *.import) [ -f $S/$b ] || cp $f $S/;; *) cp $f $S/;; esac; }; done
cp /home/user/nothistorygame/docs/_ajan/blender/sokak/sokak_model_yeni.txt /root/is/kucuk_g/scripts/level/sokak_model.gd
(cd /root/is/kucuk_g; timeout 1800 /root/is/gd/godot --headless --import > /root/is/import_g.log 2>&1); mkdir -p $1; SAYIM=1 SURE=1500 bash /root/is/arac/kare_g.sh $1 $2 2>&1 | grep -v "at: \|vsync"; echo "KARE2 BITTI $(date -u +%H:%M)"
